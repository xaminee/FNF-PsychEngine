package substates;

import backend.WeekData;
import backend.Highscore;
import backend.Song;

import objects.Character;
import states.StoryMenuState;
import states.FreeplayState;
import options.OptionsState;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import openfl.geom.Rectangle;

class PauseSubState extends MusicBeatSubstate
{
	public static var songName:String = null;

	var menuItems:Array<String> = [
		'RESUME',
		'RESTART SONG',
		'SKIP +15s',
		'BOTPLAY',
		'PRACTICE MODE',
		'OPTIONS',
		'EXIT TO MENU'
	];

	var curSelected:Int = 0;
	var isClosing:Bool = false;

	var bg:FlxSprite;
	var pauseMusic:FlxSound;

	// Left menu cards
	var cardShadows:Array<FlxSprite> = [];
	var cardBgs:Array<FlxSprite> = [];
	var cardLabels:Array<FlxText> = [];
	var cardBaseX:Float = 58;
	var cardBaseY:Float = 132;

	// Right showcase panel + Live Characters
	var infoShadow:FlxSprite;
	var infoBg:FlxSprite;
	var infoTitle:FlxText;
	var infoDiff:FlxText;
	var infoStats:FlxText;
	var dadPreview:Character;
	var bfPreview:Character;
	var infoBaseX:Float = 560;
	var danceTimer:Float = 0;

	// Palette matching MainMenuState & FreeplayState
	static inline var COL_BG_DARK:Int = 0xFF12081F;
	static inline var COL_CHECKER:Int = 0xFF1A0D2E;
	static inline var COL_PURPLE:Int = 0xFF5B2EFF;
	static inline var COL_CARD_DARK:Int = 0xFF241142;
	static inline var COL_PINK:Int = 0xFFFF2AA8;
	static inline var COL_CYAN:Int = 0xFF00F0FF;
	static inline var COL_YELLOW:Int = 0xFFFFE600;
	static inline var COL_SHADOW:Int = 0xFF090312;

	public function new(x:Float = 0, y:Float = 0)
	{
		super();
	}

	override function create()
	{
		FlxG.mouse.visible = true;

		// Pause background PlayState rendering completely = 0% GPU/CPU waste!
		if (PlayState.instance != null)
			PlayState.instance.persistentDraw = false;

		pauseMusic = new FlxSound();
		try
		{
			var pauseSong:String = getPauseSong();
			if (pauseSong != null)
				pauseMusic.loadEmbedded(Paths.music(pauseSong), true, true);
		}
		catch (e:Dynamic) {}
		pauseMusic.volume = 0;
		pauseMusic.play(false, FlxG.random.int(0, Std.int(pauseMusic.length / 2)));
		FlxG.sound.list.add(pauseMusic);

		// 1. Lightweight Arcade checkerboard backdrop
		bg = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, COL_BG_DARK);
		var tileSize:Int = 48;
		var cols:Int = Math.ceil(FlxG.width / tileSize);
		var rows:Int = Math.ceil(FlxG.height / tileSize);
		for (r in 0...rows)
		{
			for (c in 0...cols)
			{
				if ((r + c) % 2 == 0)
					bg.pixels.fillRect(new Rectangle(c * tileSize, r * tileSize, tileSize, tileSize), COL_CHECKER);
			}
		}
		bg.dirty = true;
		bg.alpha = 0;
		bg.scrollFactor.set();
		add(bg);
		FlxTween.tween(bg, {alpha: 1}, 0.18, {ease: FlxEase.quadOut});

		// 2. Top-left PAUSED header
		var headerShadow:FlxSprite = new FlxSprite(64, 42).makeGraphic(290, 58, COL_PINK);
		headerShadow.angle = -3;
		headerShadow.scrollFactor.set();
		add(headerShadow);

		var headerBg:FlxSprite = new FlxSprite(58, 36).makeGraphic(290, 58, COL_PURPLE);
		headerBg.angle = -3;
		headerBg.scrollFactor.set();
		add(headerBg);

		var headerTxt:FlxText = new FlxText(58, 46, 290, "PAUSED", 34);
		headerTxt.setFormat(Paths.font("vcr.ttf"), 34, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		headerTxt.borderSize = 3;
		headerTxt.angle = -3;
		headerTxt.scrollFactor.set();
		add(headerTxt);

		// 3. Left-side Menu Cards (slide-in animation)
		var cardW:Int = 390;
		var cardH:Int = 56;
		var gapY:Float = 14;

		for (i in 0...menuItems.length)
		{
			var cy:Float = cardBaseY + i * (cardH + gapY);
			var startX:Float = cardBaseX - 360;

			var shadow:FlxSprite = new FlxSprite(startX + 7, cy + 6).makeGraphic(cardW, cardH, FlxColor.WHITE);
			shadow.color = COL_PINK;
			shadow.angle = -2;
			shadow.scrollFactor.set();
			add(shadow);
			cardShadows.push(shadow);

			var bgCard:FlxSprite = new FlxSprite(startX, cy).makeGraphic(cardW, cardH, FlxColor.WHITE);
			bgCard.color = COL_CARD_DARK;
			bgCard.angle = -2;
			bgCard.scrollFactor.set();
			add(bgCard);
			cardBgs.push(bgCard);

			var label:FlxText = new FlxText(startX + 18, cy + 14, cardW - 36, getItemLabel(i), 24);
			label.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
			label.borderSize = 2;
			label.angle = -2;
			label.scrollFactor.set();
			add(label);
			cardLabels.push(label);

			var delay:Float = i * 0.025;
			FlxTween.tween(shadow, {x: cardBaseX + 7}, 0.25, {ease: FlxEase.backOut, startDelay: delay});
			FlxTween.tween(bgCard, {x: cardBaseX}, 0.25, {ease: FlxEase.backOut, startDelay: delay});
			FlxTween.tween(label, {x: cardBaseX + 18}, 0.25, {ease: FlxEase.backOut, startDelay: delay});
		}

		// 4. Right-side Song Info & Live Characters Showcase
		var infoStartX:Float = infoBaseX + 420;
		infoShadow = new FlxSprite(infoStartX + 10, 96).makeGraphic(650, 560, COL_CYAN);
		infoShadow.angle = -2;
		infoShadow.scrollFactor.set();
		add(infoShadow);

		infoBg = new FlxSprite(infoStartX, 86).makeGraphic(650, 560, COL_PURPLE);
		infoBg.angle = -2;
		infoBg.scrollFactor.set();
		add(infoBg);

		var songTitleStr:String = (PlayState.SONG != null) ? PlayState.SONG.song.toUpperCase() : "SONG";
		infoTitle = new FlxText(infoStartX + 20, 108, 610, songTitleStr, 32);
		infoTitle.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		infoTitle.borderSize = 3;
		infoTitle.angle = -2;
		infoTitle.scrollFactor.set();
		add(infoTitle);

		var diffStr:String = Difficulty.getString().toUpperCase();
		infoDiff = new FlxText(infoStartX + 20, 148, 610, "DIFFICULTY: " + diffStr, 18);
		infoDiff.setFormat(Paths.font("vcr.ttf"), 18, COL_YELLOW, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		infoDiff.borderSize = 2;
		infoDiff.angle = -2;
		infoDiff.scrollFactor.set();
		add(infoDiff);

		var acc:Float = (PlayState.instance != null) ? CoolUtil.floorDecimal(PlayState.instance.ratingPercent * 100, 2) : 0;
		var statsStr:String =
			"SCORE: " + (PlayState.instance != null ? Std.string(PlayState.instance.songScore) : "0") +
			"   |   ACCURACY: " + acc + "%\n" +
			"MISSES: " + (PlayState.instance != null ? Std.string(PlayState.instance.songMisses) : "0") +
			"   |   BLUEBALLED: " + PlayState.deathCounter;

		infoStats = new FlxText(infoStartX + 20, 182, 610, statsStr, 19);
		infoStats.setFormat(Paths.font("vcr.ttf"), 19, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		infoStats.borderSize = 2;
		infoStats.angle = -2;
		infoStats.scrollFactor.set();
		add(infoStats);

		// Spawn Opponent & BF Characters safely
		var p2:String = (PlayState.SONG != null && PlayState.SONG.player2 != null) ? PlayState.SONG.player2 : 'dad';
		var p1:String = (PlayState.SONG != null && PlayState.SONG.player1 != null) ? PlayState.SONG.player1 : 'bf';

		try
		{
			dadPreview = new Character(infoStartX + 60, 290, p2, false);
			dadPreview.scale.set(0.55, 0.55);
			dadPreview.updateHitbox();
			dadPreview.scrollFactor.set();
			dadPreview.dance();
			add(dadPreview);
		}
		catch (e:Dynamic) { dadPreview = null; }

		try
		{
			bfPreview = new Character(infoStartX + 340, 320, p1, true);
			bfPreview.scale.set(0.55, 0.55);
			bfPreview.updateHitbox();
			bfPreview.scrollFactor.set();
			bfPreview.dance();
			add(bfPreview);
		}
		catch (e:Dynamic) { bfPreview = null; }

		FlxTween.tween(infoShadow, {x: infoBaseX + 10}, 0.28, {ease: FlxEase.backOut});
		FlxTween.tween(infoBg, {x: infoBaseX}, 0.28, {ease: FlxEase.backOut});
		FlxTween.tween(infoTitle, {x: infoBaseX + 20}, 0.28, {ease: FlxEase.backOut});
		FlxTween.tween(infoDiff, {x: infoBaseX + 20}, 0.28, {ease: FlxEase.backOut});
		FlxTween.tween(infoStats, {x: infoBaseX + 20}, 0.28, {ease: FlxEase.backOut});
		if (dadPreview != null) FlxTween.tween(dadPreview, {x: infoBaseX + 60}, 0.28, {ease: FlxEase.backOut});
		if (bfPreview != null) FlxTween.tween(bfPreview, {x: infoBaseX + 340}, 0.28, {ease: FlxEase.backOut});

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		changeSelection(0);

		super.create();
	}

	function getItemLabel(i:Int):String
	{
		var item:String = menuItems[i];
		if (item == 'BOTPLAY')
			return 'BOTPLAY: ' + ((PlayState.instance != null && PlayState.instance.cpuControlled) ? 'ON' : 'OFF');
		if (item == 'PRACTICE MODE')
			return 'PRACTICE: ' + ((PlayState.instance != null && PlayState.instance.practiceMode) ? 'ON' : 'OFF');
		return item;
	}

	function getPauseSong():String
	{
		var formattedSongName:String = (songName != null ? Paths.formatToSongPath(songName) : '');
		var formattedPauseMusic:String = Paths.formatToSongPath(ClientPrefs.data.pauseMusic);
		if (formattedSongName == 'none' || (formattedSongName != '' && formattedPauseMusic == 'none')) return null;
		return (formattedSongName != '') ? formattedSongName : formattedPauseMusic;
	}

	override function update(elapsed:Float)
	{
		if (pauseMusic != null && pauseMusic.volume < 0.5)
			pauseMusic.volume += 0.01 * elapsed;

		super.update(elapsed);

		if (isClosing) return;

		// Keep preview characters dancing on beat
		danceTimer += elapsed;
		if (danceTimer >= 0.48)
		{
			danceTimer = 0;
			if (dadPreview != null) dadPreview.dance();
			if (bfPreview != null) bfPreview.dance();
		}

		if (controls.UI_UP_P)
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			changeSelection(-1);
		}
		if (controls.UI_DOWN_P)
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			changeSelection(1);
		}

		if (FlxG.mouse.wheel != 0)
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.3);
			changeSelection(-FlxG.mouse.wheel);
		}

		for (i in 0...cardBgs.length)
		{
			if (FlxG.mouse.overlaps(cardBgs[i], camera))
			{
				if ((FlxG.mouse.deltaX != 0 || FlxG.mouse.deltaY != 0) && curSelected != i)
				{
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
					curSelected = i;
					changeSelection(0);
				}
				if (FlxG.mouse.justPressed)
				{
					activateSelection();
					break;
				}
			}
		}

		if (!isClosing)
		{
			if (controls.BACK || FlxG.mouse.justPressedRight)
				animateAndClose();
			else if (controls.ACCEPT)
				activateSelection();
		}
	}

	function changeSelection(change:Int = 0)
	{
		curSelected += change;
		if (curSelected < 0) curSelected = menuItems.length - 1;
		if (curSelected >= menuItems.length) curSelected = 0;

		for (i in 0...cardBgs.length)
		{
			var isSel:Bool = (i == curSelected);
			cardBgs[i].color = isSel ? COL_PINK : COL_CARD_DARK;
			cardShadows[i].color = isSel ? COL_YELLOW : COL_PINK;
			cardLabels[i].color = isSel ? FlxColor.WHITE : 0xFFE2D4FF;
		}
	}

	function activateSelection()
	{
		var daSelected:String = menuItems[curSelected];
		switch (daSelected)
		{
			case 'RESUME':
				animateAndClose();

			case 'RESTART SONG':
				restartSong();

			case 'SKIP +15s':
				if (PlayState.instance != null && FlxG.sound.music != null)
				{
					var targetTime:Float = Conductor.songPosition + 15000;
					if (targetTime >= FlxG.sound.music.length - 1000)
						targetTime = FlxG.sound.music.length - 1000;
					PlayState.instance.clearNotesBefore(targetTime);
					PlayState.instance.setSongTime(targetTime);
					animateAndClose();
				}

			case 'BOTPLAY':
				if (PlayState.instance != null)
				{
					PlayState.instance.cpuControlled = !PlayState.instance.cpuControlled;
					PlayState.changedDifficulty = true;
					PlayState.instance.botplayTxt.visible = PlayState.instance.cpuControlled;
					PlayState.instance.botplayTxt.alpha = 1;
					PlayState.instance.botplaySine = 0;
					cardLabels[curSelected].text = getItemLabel(curSelected);
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
				}

			case 'PRACTICE MODE':
				if (PlayState.instance != null)
				{
					PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
					PlayState.changedDifficulty = true;
					cardLabels[curSelected].text = getItemLabel(curSelected);
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
				}

			case 'OPTIONS':
				PlayState.instance.paused = true;
				PlayState.instance.vocals.volume = 0;
				MusicBeatState.switchState(new OptionsState());
				if (ClientPrefs.data.pauseMusic != 'None')
				{
					FlxG.sound.playMusic(Paths.music(Paths.formatToSongPath(ClientPrefs.data.pauseMusic)), pauseMusic.volume);
					FlxTween.tween(FlxG.sound.music, {volume: 1}, 0.8);
					FlxG.sound.music.time = pauseMusic.time;
				}
				OptionsState.onPlayState = true;

			case 'EXIT TO MENU':
				#if DISCORD_ALLOWED
				DiscordClient.resetClientID();
				#end
				PlayState.deathCounter = 0;
				PlayState.seenCutscene = false;
				Mods.loadTopMod();
				if (PlayState.isStoryMode)
					MusicBeatState.switchState(new StoryMenuState());
				else
					MusicBeatState.switchState(new FreeplayState());
				FlxG.sound.playMusic(Paths.music('freakyMenu'));
				PlayState.changedDifficulty = false;
				PlayState.chartingMode = false;
				FlxG.camera.followLerp = 0;
		}
	}

	function animateAndClose()
	{
		if (isClosing) return;
		isClosing = true;
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.5);

		if (PlayState.instance != null)
			PlayState.instance.persistentDraw = true;

		FlxTween.tween(bg, {alpha: 0}, 0.16, {ease: FlxEase.quadIn});

		for (i in 0...cardBgs.length)
		{
			FlxTween.cancelTweensOf(cardBgs[i]);
			FlxTween.cancelTweensOf(cardShadows[i]);
			FlxTween.cancelTweensOf(cardLabels[i]);
			FlxTween.tween(cardBgs[i], {x: cardBaseX - 420}, 0.16, {ease: FlxEase.quadIn});
			FlxTween.tween(cardShadows[i], {x: cardBaseX - 413}, 0.16, {ease: FlxEase.quadIn});
			FlxTween.tween(cardLabels[i], {x: cardBaseX - 402}, 0.16, {ease: FlxEase.quadIn});
		}

		FlxTween.tween(infoShadow, {x: FlxG.width + 60}, 0.16, {ease: FlxEase.quadIn});
		FlxTween.tween(infoBg, {x: FlxG.width + 50}, 0.16, {ease: FlxEase.quadIn});
		FlxTween.tween(infoTitle, {x: FlxG.width + 70}, 0.16, {ease: FlxEase.quadIn});
		FlxTween.tween(infoDiff, {x: FlxG.width + 70}, 0.16, {ease: FlxEase.quadIn});
		FlxTween.tween(infoStats, {x: FlxG.width + 70}, 0.16, {ease: FlxEase.quadIn});
		if (dadPreview != null) FlxTween.tween(dadPreview, {x: FlxG.width + 110}, 0.16, {ease: FlxEase.quadIn});
		if (bfPreview != null)
		{
			FlxTween.tween(bfPreview, {x: FlxG.width + 390}, 0.16, {
				ease: FlxEase.quadIn,
				onComplete: function(_)
				{
					close();
				}
			});
		}
		else
		{
			FlxTween.tween(infoBg, {alpha: 0}, 0.16, {
				onComplete: function(_) { close(); }
			});
		}
	}

	public static function restartSong(noTrans:Bool = false)
	{
		PlayState.instance.paused = true;
		FlxG.sound.music.volume = 0;
		PlayState.instance.vocals.volume = 0;

		if (noTrans)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
		}
		MusicBeatState.resetState();
	}

	override function destroy()
	{
		if (PlayState.instance != null)
			PlayState.instance.persistentDraw = true;
		if (pauseMusic != null) pauseMusic.destroy();
		super.destroy();
	}
}
