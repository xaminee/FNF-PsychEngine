package states;

import backend.WeekData;
import backend.Highscore;
import backend.Song;

import objects.HealthIcon;
import objects.MusicPlayer;

import options.GameplayChangersSubstate;
import substates.ResetScoreSubState;

import flixel.math.FlxMath;
import flixel.util.FlxDestroyUtil;
import flixel.util.FlxSpriteUtil;

import openfl.utils.Assets;

import haxe.Json;

class FreeplayState extends MusicBeatState
{
	var songs:Array<SongMetadata> = [];

	private static var curSelected:Int = 0;
	var lerpSelected:Float = 0;
	var curDifficulty:Int = -1;
	private static var lastDifficultyName:String = Difficulty.getDefault();

	public var scoreBG:FlxSprite;
	var scoreCardBg:FlxSprite;
	var scoreCardGlow:FlxSprite;
	var scoreCardAccent:FlxSprite;
	var scoreTitle:FlxText;
	public var scoreText:FlxText;
	var accuracyText:FlxText;
	var diffPillBg:FlxSprite;
	public var diffText:FlxText;

	var lerpScore:Int = 0;
	var lerpRating:Float = 0;
	var intendedScore:Int = 0;
	var intendedRating:Float = 0;

	private var grpSongs:FlxTypedGroup<Alphabet>;
	private var iconArray:Array<HealthIcon> = [];

	// Pooled rounded cards for smooth performance
	var rowCards:Array<FlxSprite> = [];
	var activeCardGlow:FlxSprite;
	var particles:Array<FlxSprite> = [];
	var particleSpeeds:Array<Float> = [];
	var animTimer:Float = 0;

	var bg:FlxSprite;
	var intendedColor:Int;

	var missingTextBG:FlxSprite;
	var missingText:FlxText;

	var bottomString:String;
	var bottomText:FlxText;
	var bottomBG:FlxSprite;

	var player:MusicPlayer;

	override function create()
	{
		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		if(WeekData.weeksList.length < 1)
		{
			FlxTransitionableState.skipNextTransIn = true;
			persistentUpdate = false;
			MusicBeatState.switchState(new states.ErrorState("NO WEEKS ADDED FOR FREEPLAY\n\nPress ACCEPT to go to the Week Editor Menu.\nPress BACK to return to Main Menu.",
				function() MusicBeatState.switchState(new states.editors.WeekEditorState()),
				function() MusicBeatState.switchState(new states.MainMenuState())));
			return;
		}

		for (i in 0...WeekData.weeksList.length)
		{
			if(weekIsLocked(WeekData.weeksList[i])) continue;

			var leWeek:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			WeekData.setDirectoryFromWeek(leWeek);
			for (song in leWeek.songs)
			{
				var colors:Array<Int> = song[2];
				if(colors == null || colors.length < 3)
				{
					colors = [146, 113, 253];
				}
				addSong(song[0], i, song[1], FlxColor.fromRGB(colors[0], colors[1], colors[2]));
			}
		}
		Mods.loadTopMod();

		bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);
		bg.screenCenter();

		var darkOverlay:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF070914);
		darkOverlay.alpha = 0.56;
		darkOverlay.scrollFactor.set();
		add(darkOverlay);

		// Floating glowing particles
		for (i in 0...10)
		{
			var sz:Int = FlxG.random.int(6, 14);
			var p:FlxSprite = new FlxSprite(FlxG.random.float(40, FlxG.width - 40), FlxG.random.float(0, FlxG.height)).makeGraphic(sz, sz, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawCircle(p, sz / 2, sz / 2, sz / 2, 0xFFFFFFFF);
			p.alpha = FlxG.random.float(0.12, 0.32);
			p.scrollFactor.set();
			add(p);
			particles.push(p);
			particleSpeeds.push(FlxG.random.float(18, 45));
		}

		// Header title
		var headerTxt:FlxText = new FlxText(48, 22, 0, "FREEPLAY", 28);
		headerTxt.setFormat(Paths.font("vcr.ttf"), 28, 0xFFEAF0FF, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		headerTxt.scrollFactor.set();
		add(headerTxt);

		// Pool of rounded song cards (max 10 visible at once)
		for (k in 0...10)
		{
			var rCard:FlxSprite = new FlxSprite(-800, 0).makeGraphic(680, 96, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawRoundRect(rCard, 0, 0, 680, 96, 26, 26, 0xFF0D1122, {thickness: 2, color: 0xFF2B3659});
			rCard.alpha = 0.78;
			rCard.visible = false;
			rCard.scrollFactor.set();
			add(rCard);
			rowCards.push(rCard);
		}

		activeCardGlow = new FlxSprite(-800, 0).makeGraphic(688, 104, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(activeCardGlow, 0, 0, 688, 104, 28, 28, FlxColor.TRANSPARENT, {thickness: 4, color: 0xFFFFFFFF});
		activeCardGlow.alpha = 0.85;
		activeCardGlow.visible = false;
		activeCardGlow.scrollFactor.set();
		add(activeCardGlow);

		grpSongs = new FlxTypedGroup<Alphabet>();
		add(grpSongs);

		for (i in 0...songs.length)
		{
			var songText:Alphabet = new Alphabet(66, 310, songs[i].songName, true);
			songText.targetY = i;
			grpSongs.add(songText);

			songText.scaleX = Math.min(1, 510 / songText.width);
			songText.snapToPosition();

			Mods.currentModDirectory = songs[i].folder;
			var icon:HealthIcon = new HealthIcon(songs[i].songCharacter);
			icon.sprTracker = songText;

			songText.visible = songText.active = songText.isMenuItem = false;
			icon.visible = icon.active = false;

			iconArray.push(icon);
			add(icon);
		}
		WeekData.setDirectoryFromWeek();

		// Right-side rounded Score & Difficulty Card
		var cardX:Float = 785;
		var cardY:Float = 120;
		var cardW:Int = 455;
		var cardH:Int = 285;

		scoreCardGlow = new FlxSprite(cardX - 4, cardY - 4).makeGraphic(cardW + 8, cardH + 8, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(scoreCardGlow, 0, 0, cardW + 8, cardH + 8, 30, 30, 0xFFFFFFFF);
		scoreCardGlow.alpha = 0.25;
		scoreCardGlow.scrollFactor.set();
		add(scoreCardGlow);

		scoreCardBg = new FlxSprite(cardX, cardY).makeGraphic(cardW, cardH, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(scoreCardBg, 0, 0, cardW, cardH, 28, 28, 0xFF0C1020, {thickness: 2, color: 0xFF2F3C63});
		scoreCardBg.alpha = 0.88;
		scoreCardBg.scrollFactor.set();
		add(scoreCardBg);
		scoreBG = scoreCardBg;

		scoreCardAccent = new FlxSprite(cardX + 28, cardY + 22).makeGraphic(cardW - 56, 4, 0xFFFFFFFF);
		scoreCardAccent.scrollFactor.set();
		add(scoreCardAccent);

		scoreTitle = new FlxText(cardX + 24, cardY + 38, cardW - 48, "PERSONAL BEST", 18);
		scoreTitle.setFormat(Paths.font("vcr.ttf"), 18, 0xFF94A3C8, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreTitle.scrollFactor.set();
		add(scoreTitle);

		scoreText = new FlxText(cardX + 24, cardY + 72, cardW - 48, "0", 44);
		scoreText.setFormat(Paths.font("vcr.ttf"), 44, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreText.scrollFactor.set();
		add(scoreText);

		accuracyText = new FlxText(cardX + 24, cardY + 128, cardW - 48, "Accuracy: 0.00%", 22);
		accuracyText.setFormat(Paths.font("vcr.ttf"), 22, 0xFF00E5FF, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		accuracyText.scrollFactor.set();
		add(accuracyText);

		diffPillBg = new FlxSprite(cardX + 60, cardY + 188).makeGraphic(cardW - 120, 56, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(diffPillBg, 0, 0, cardW - 120, 56, 24, 24, 0xFF151C36, {thickness: 2, color: 0xFF425285});
		diffPillBg.scrollFactor.set();
		add(diffPillBg);

		diffText = new FlxText(cardX + 60, cardY + 203, cardW - 120, "", 24);
		diffText.setFormat(Paths.font("vcr.ttf"), 24, 0xFFFFD166, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		diffText.scrollFactor.set();
		add(diffText);

		missingTextBG = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		missingTextBG.alpha = 0.6;
		missingTextBG.visible = false;
		add(missingTextBG);
		
		missingText = new FlxText(50, 0, FlxG.width - 100, '', 24);
		missingText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		missingText.scrollFactor.set();
		missingText.visible = false;
		add(missingText);

		if(curSelected >= songs.length) curSelected = 0;
		bg.color = songs[curSelected].color;
		intendedColor = bg.color;
		lerpSelected = curSelected;

		curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(lastDifficultyName)));

		// Floating rounded bottom tip bar
		bottomBG = new FlxSprite(40, FlxG.height - 44).makeGraphic(FlxG.width - 80, 32, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(bottomBG, 0, 0, FlxG.width - 80, 32, 16, 16, 0xFF0A0D1A, {thickness: 1, color: 0xFF2B3659});
		bottomBG.alpha = 0.82;
		bottomBG.scrollFactor.set();
		add(bottomBG);

		var leText:String = Language.getPhrase("freeplay_tip", "Press SPACE to listen to the Song / Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy.");
		bottomString = leText;
		var size:Int = 15;
		bottomText = new FlxText(40, FlxG.height - 37, FlxG.width - 80, leText, size);
		bottomText.setFormat(Paths.font("vcr.ttf"), size, 0xFFD4DFF7, CENTER);
		bottomText.scrollFactor.set();
		add(bottomText);
		
		player = new MusicPlayer(this);
		add(player);
		
		changeSelection();
		updateTexts();
		positionHighscore();
		super.create();
	}

	override function closeSubState()
	{
		changeSelection(0, false);
		persistentUpdate = true;
		super.closeSubState();
	}

	public function addSong(songName:String, weekNum:Int, songCharacter:String, color:Int)
	{
		songs.push(new SongMetadata(songName, weekNum, songCharacter, color));
	}

	function weekIsLocked(name:String):Bool
	{
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked && leWeek.weekBefore.length > 0 && (!StoryMenuState.weekCompleted.exists(leWeek.weekBefore) || !StoryMenuState.weekCompleted.get(leWeek.weekBefore)));
	}

	var instPlaying:Int = -1;
	public static var vocals:FlxSound = null;
	public static var opponentVocals:FlxSound = null;
	var holdTime:Float = 0;

	var stopMusicPlay:Bool = false;
	override function update(elapsed:Float)
	{
		if(WeekData.weeksList.length < 1)
			return;

		animTimer += elapsed;
		for (i in 0...particles.length)
		{
			particles[i].y -= particleSpeeds[i] * elapsed;
			particles[i].x += Math.sin(animTimer * 1.4 + i) * 10 * elapsed;
			particles[i].color = intendedColor;
			if (particles[i].y < -20)
			{
				particles[i].y = FlxG.height + 15;
				particles[i].x = FlxG.random.float(40, FlxG.width - 40);
			}
		}

		if (FlxG.sound.music.volume < 0.7)
			FlxG.sound.music.volume += 0.5 * elapsed;

		lerpScore = Math.floor(FlxMath.lerp(intendedScore, lerpScore, Math.exp(-elapsed * 24)));
		lerpRating = FlxMath.lerp(intendedRating, lerpRating, Math.exp(-elapsed * 12));

		if (Math.abs(lerpScore - intendedScore) <= 10)
			lerpScore = intendedScore;
		if (Math.abs(lerpRating - intendedRating) <= 0.01)
			lerpRating = intendedRating;

		var ratingSplit:Array<String> = Std.string(CoolUtil.floorDecimal(lerpRating * 100, 2)).split('.');
		if(ratingSplit.length < 2)
			ratingSplit.push('');
		
		while(ratingSplit[1].length < 2)
			ratingSplit[1] += '0';

		var shiftMult:Int = 1;
		if(FlxG.keys.pressed.SHIFT) shiftMult = 3;

		if (!player.playingMusic)
		{
			scoreText.text = Std.string(lerpScore);
			accuracyText.text = "Accuracy: " + ratingSplit.join('.') + "%";
			
			if(songs.length > 1)
			{
				if(FlxG.keys.justPressed.HOME)
				{
					curSelected = 0;
					changeSelection();
					holdTime = 0;	
				}
				else if(FlxG.keys.justPressed.END)
				{
					curSelected = songs.length - 1;
					changeSelection();
					holdTime = 0;	
				}
				if (controls.UI_UP_P)
				{
					changeSelection(-shiftMult);
					holdTime = 0;
				}
				if (controls.UI_DOWN_P)
				{
					changeSelection(shiftMult);
					holdTime = 0;
				}

				if(controls.UI_DOWN || controls.UI_UP)
				{
					var checkLastHold:Int = Math.floor((holdTime - 0.5) * 10);
					holdTime += elapsed;
					var checkNewHold:Int = Math.floor((holdTime - 0.5) * 10);

					if(holdTime > 0.5 && checkNewHold - checkLastHold > 0)
						changeSelection((checkNewHold - checkLastHold) * (controls.UI_UP ? -shiftMult : shiftMult));
				}

				if(FlxG.mouse.wheel != 0)
				{
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.2);
					changeSelection(-shiftMult * FlxG.mouse.wheel, false);
				}
			}

			if (controls.UI_LEFT_P)
			{
				changeDiff(-1);
				_updateSongLastDifficulty();
			}
			else if (controls.UI_RIGHT_P)
			{
				changeDiff(1);
				_updateSongLastDifficulty();
			}
		}

		if (controls.BACK)
		{
			if (player.playingMusic)
			{
				FlxG.sound.music.stop();
				destroyFreeplayVocals();
				FlxG.sound.music.volume = 0;
				instPlaying = -1;

				player.playingMusic = false;
				player.switchPlayMusic();

				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
				FlxTween.tween(FlxG.sound.music, {volume: 1}, 1);
			}
			else 
			{
				persistentUpdate = false;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new MainMenuState());
			}
		}

		if(FlxG.keys.justPressed.CONTROL && !player.playingMusic)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}
		else if(FlxG.keys.justPressed.SPACE)
		{
			if(instPlaying != curSelected && !player.playingMusic)
			{
				destroyFreeplayVocals();
				FlxG.sound.music.volume = 0;

				Mods.currentModDirectory = songs[curSelected].folder;
				var poop:String = Highscore.formatSong(songs[curSelected].songName.toLowerCase(), curDifficulty);
				Song.loadFromJson(poop, songs[curSelected].songName.toLowerCase());
				if (PlayState.SONG.needsVoices)
				{
					vocals = new FlxSound();
					try
					{
						var playerVocals:String = getVocalFromCharacter(PlayState.SONG.player1);
						var loadedVocals = Paths.voices(PlayState.SONG.song, (playerVocals != null && playerVocals.length > 0) ? playerVocals : 'Player');
						if(loadedVocals == null) loadedVocals = Paths.voices(PlayState.SONG.song);
						
						if(loadedVocals != null && loadedVocals.length > 0)
						{
							vocals.loadEmbedded(loadedVocals);
							FlxG.sound.list.add(vocals);
							vocals.persist = vocals.looped = true;
							vocals.volume = 0.8;
							vocals.play();
							vocals.pause();
						}
						else vocals = FlxDestroyUtil.destroy(vocals);
					}
					catch(e:Dynamic)
					{
						vocals = FlxDestroyUtil.destroy(vocals);
					}
					
					opponentVocals = new FlxSound();
					try
					{
						var oppVocals:String = getVocalFromCharacter(PlayState.SONG.player2);
						var loadedVocals = Paths.voices(PlayState.SONG.song, (oppVocals != null && oppVocals.length > 0) ? oppVocals : 'Opponent');
						
						if(loadedVocals != null && loadedVocals.length > 0)
						{
							opponentVocals.loadEmbedded(loadedVocals);
							FlxG.sound.list.add(opponentVocals);
							opponentVocals.persist = opponentVocals.looped = true;
							opponentVocals.volume = 0.8;
							opponentVocals.play();
							opponentVocals.pause();
						}
						else opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
					}
					catch(e:Dynamic)
					{
						opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
					}
				}

				FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 0.8);
				FlxG.sound.music.pause();
				instPlaying = curSelected;

				player.playingMusic = true;
				player.curTime = 0;
				player.switchPlayMusic();
				player.pauseOrResume(true);
			}
			else if (instPlaying == curSelected && player.playingMusic)
			{
				player.pauseOrResume(!player.playing);
			}
		}
		else if (controls.ACCEPT && !player.playingMusic)
		{
			persistentUpdate = false;
			var songLowercase:String = Paths.formatToSongPath(songs[curSelected].songName);
			var poop:String = Highscore.formatSong(songLowercase, curDifficulty);

			try
			{
				Song.loadFromJson(poop, songLowercase);
				PlayState.isStoryMode = false;
				PlayState.storyDifficulty = curDifficulty;
			}
			catch(e:haxe.Exception)
			{
				trace('ERROR! ${e.message}');

				var errorStr:String = e.message;
				if(errorStr.contains('There is no TEXT asset with an ID of')) errorStr = 'Missing file: ' + errorStr.substring(errorStr.indexOf(songLowercase), errorStr.length-1);
				else errorStr += '\n\n' + e.stack;

				missingText.text = 'ERROR WHILE LOADING CHART:\n$errorStr';
				missingText.screenCenter(Y);
				missingText.visible = true;
				missingTextBG.visible = true;
				FlxG.sound.play(Paths.sound('cancelMenu'));

				updateTexts(elapsed);
				super.update(elapsed);
				return;
			}

			@:privateAccess
			if(PlayState._lastLoadedModDirectory != Mods.currentModDirectory)
			{
				Paths.freeGraphicsFromMemory();
			}
			LoadingState.prepareToSong();
			LoadingState.loadAndSwitchState(new PlayState());
			#if !SHOW_LOADING_SCREEN FlxG.sound.music.stop(); #end
			stopMusicPlay = true;

			destroyFreeplayVocals();
			#if (MODS_ALLOWED && DISCORD_ALLOWED)
			DiscordClient.loadModRPC();
			#end
		}
		else if(controls.RESET && !player.playingMusic)
		{
			persistentUpdate = false;
			openSubState(new ResetScoreSubState(songs[curSelected].songName, curDifficulty, songs[curSelected].songCharacter));
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		updateTexts(elapsed);
		super.update(elapsed);
	}
	
	function getVocalFromCharacter(char:String)
	{
		try
		{
			var path:String = Paths.getPath('characters/$char.json', TEXT);
			#if MODS_ALLOWED
			var character:Dynamic = Json.parse(File.getContent(path));
			#else
			var character:Dynamic = Json.parse(Assets.getText(path));
			#end
			return character.vocals_file;
		}
		catch (e:Dynamic) {}
		return null;
	}

	public static function destroyFreeplayVocals() {
		if(vocals != null) vocals.stop();
		vocals = FlxDestroyUtil.destroy(vocals);

		if(opponentVocals != null) opponentVocals.stop();
		opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
	}

	public function positionHighscore():Void
	{
		if(scoreCardBg == null) return;

		var cardX:Float = scoreCardBg.x;
		var cardY:Float = scoreCardBg.y;
		var cardW:Float = scoreCardBg.width;

		if(scoreCardGlow != null)
		{
			scoreCardGlow.x = cardX - 4;
			scoreCardGlow.y = cardY - 4;
		}
		if(scoreCardAccent != null)
		{
			scoreCardAccent.x = cardX + 28;
			scoreCardAccent.y = cardY + 22;
		}
		if(scoreTitle != null)
		{
			scoreTitle.x = cardX + 24;
			scoreTitle.y = cardY + 38;
		}
		if(scoreText != null)
		{
			scoreText.x = cardX + 24;
			scoreText.y = cardY + 72;
		}
		if(accuracyText != null)
		{
			accuracyText.x = cardX + 24;
			accuracyText.y = cardY + 128;
		}
		if(diffPillBg != null)
		{
			diffPillBg.x = cardX + 60;
			diffPillBg.y = cardY + 188;
		}
		if(diffText != null)
		{
			diffText.x = cardX + 60;
			diffText.y = cardY + 203;
		}
	}

	function changeDiff(change:Int = 0)
	{
		if (player.playingMusic)
			return;

		curDifficulty = FlxMath.wrap(curDifficulty + change, 0, Difficulty.list.length-1);
		#if !switch
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		#end

		lastDifficultyName = Difficulty.getString(curDifficulty, false);
		var displayDiff:String = Difficulty.getString(curDifficulty);
		if (Difficulty.list.length > 1)
			diffText.text = '< ' + displayDiff.toUpperCase() + ' >';
		else
			diffText.text = displayDiff.toUpperCase();

		missingText.visible = false;
		missingTextBG.visible = false;
		positionHighscore();
	}

	function changeSelection(change:Int = 0, playSound:Bool = true)
	{
		if (player.playingMusic)
			return;

		curSelected = FlxMath.wrap(curSelected + change, 0, songs.length-1);
		_updateSongLastDifficulty();
		if(playSound) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		var newColor:Int = songs[curSelected].color;
		if(newColor != intendedColor)
		{
			intendedColor = newColor;
			FlxTween.cancelTweensOf(bg);
			FlxTween.color(bg, 0.8, bg.color, intendedColor);
		}

		scoreCardGlow.color = newColor;
		scoreCardAccent.color = newColor;
		accuracyText.color = newColor;
		activeCardGlow.color = newColor;

		for (num => item in grpSongs.members)
		{
			var icon:HealthIcon = iconArray[num];
			item.alpha = 0.6;
			icon.alpha = 0.6;
			if (item.targetY == curSelected)
			{
				item.alpha = 1;
				icon.alpha = 1;
			}
		}
		
		Mods.currentModDirectory = songs[curSelected].folder;
		PlayState.storyWeek = songs[curSelected].week;
		Difficulty.loadFromWeek();
		
		var savedDiff:String = songs[curSelected].lastDifficulty;
		var lastDiff:Int = Difficulty.list.indexOf(lastDifficultyName);
		if(savedDiff != null && Difficulty.list.contains(savedDiff))
			curDifficulty = Math.round(Math.max(0, Difficulty.list.indexOf(savedDiff)));
		else if(lastDiff > -1)
			curDifficulty = lastDiff;
		else if(Difficulty.list.contains(Difficulty.getDefault()))
			curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(Difficulty.getDefault())));
		else
			curDifficulty = 0;

		changeDiff();
		_updateSongLastDifficulty();
	}

	inline private function _updateSongLastDifficulty()
		songs[curSelected].lastDifficulty = Difficulty.getString(curDifficulty, false);

	var _drawDistance:Int = 4;
	var _lastVisibles:Array<Int> = [];
	public function updateTexts(elapsed:Float = 0.0)
	{
		lerpSelected = FlxMath.lerp(curSelected, lerpSelected, Math.exp(-elapsed * 9.6));
		for (i in _lastVisibles)
		{
			grpSongs.members[i].visible = grpSongs.members[i].active = false;
			iconArray[i].visible = iconArray[i].active = false;
		}
		_lastVisibles = [];

		for (card in rowCards)
			card.visible = false;
		activeCardGlow.visible = false;

		var min:Int = Math.round(Math.max(0, Math.min(songs.length, lerpSelected - _drawDistance)));
		var max:Int = Math.round(Math.max(0, Math.min(songs.length, lerpSelected + _drawDistance)));
		var cardIdx:Int = 0;
		for (i in min...max)
		{
			var item:Alphabet = grpSongs.members[i];
			item.visible = item.active = true;
			item.x = ((item.targetY - lerpSelected) * item.distancePerItem.x) + item.startPosition.x;
			item.y = ((item.targetY - lerpSelected) * 1.3 * item.distancePerItem.y) + item.startPosition.y;

			if (cardIdx < rowCards.length)
			{
				var rCard:FlxSprite = rowCards[cardIdx];
				rCard.visible = true;
				rCard.x = item.x - 24;
				rCard.y = item.y - 14;
				rCard.alpha = (i == curSelected) ? 0.92 : 0.58;

				if (i == curSelected)
				{
					activeCardGlow.visible = true;
					activeCardGlow.x = rCard.x - 4;
					activeCardGlow.y = rCard.y - 4;
				}
				cardIdx++;
			}

			var icon:HealthIcon = iconArray[i];
			icon.visible = icon.active = true;
			_lastVisibles.push(i);
		}
	}

	override function destroy():Void
	{
		super.destroy();

		FlxG.autoPause = ClientPrefs.data.autoPause;
		if (!FlxG.sound.music.playing && !stopMusicPlay)
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
	}	
}

class SongMetadata
{
	public var songName:String = "";
	public var week:Int = 0;
	public var songCharacter:String = "";
	public var color:Int = -7179779;
	public var folder:String = "";
	public var lastDifficulty:String = null;

	public function new(song:String, week:Int, songCharacter:String, color:Int)
	{
		this.songName = song;
		this.week = week;
		this.songCharacter = songCharacter;
		this.color = color;
		this.folder = Mods.currentModDirectory;
		if(this.folder == null) this.folder = '';
	}
}
