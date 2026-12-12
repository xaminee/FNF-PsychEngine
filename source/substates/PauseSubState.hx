package substates;

import backend.WeekData;
import backend.Highscore;
import backend.Song;

import flixel.util.FlxStringUtil;
import flixel.util.FlxSpriteUtil;

import states.StoryMenuState;
import states.FreeplayState;
import options.OptionsState;

class PauseSubState extends MusicBeatSubstate
{
	var menuItems:Array<String> = [];
	var curSelected:Int = 0;

	var pauseMusic:FlxSound;
	var missingTextBG:FlxSprite;
	var missingText:FlxText;

	public static var songName:String = null;

	// Visual UI elements
	var bgOverlay:FlxSprite;
	var leftPanel:FlxSprite;
	var accentLine:FlxSprite;
	var titleTxt:FlxText;
	var songTxt:FlxText;

	var optBgs:Array<FlxSprite> = [];
	var optGlows:Array<FlxSprite> = [];
	var optTexts:Array<FlxText> = [];
	var optBaseX:Float = 46;

	var statCardBg:FlxSprite;
	var statCardGlow:FlxSprite;
	var statHeader:FlxText;
	var statLine1:FlxText;
	var statLine2:FlxText;

	var orbitOuter:FlxSprite;
	var orbitInner:FlxSprite;
	var charBF:FlxSprite;
	var charDad:FlxSprite;
	var previewDad:Bool = false;

	var bfColor:FlxColor = 0xFF00E5FF;
	var dadColor:FlxColor = 0xFFFF4D8D;
	var themeColor:FlxColor = 0xFF00E5FF;

	var animTimer:Float = 0;
	var introT:Float = 0;
	var cantUnpause:Float = 0.12;
	var charBaseY:Float = 290;

	override function create()
	{
		menuItems = ['RESUME', 'RESTART', 'SKIP +15s', 'BOTPLAY', 'PRACTICE', 'OPTIONS', 'EXIT TO MENU'];
		if (PlayState.chartingMode)
			menuItems.insert(3, 'END SONG');

		pauseMusic = new FlxSound();
		try
		{
			var pauseSong:String = getPauseSong();
			if(pauseSong != null) pauseMusic.loadEmbedded(Paths.music(pauseSong), true, true);
		}
		catch(e:Dynamic) {}
		pauseMusic.volume = 0;
		pauseMusic.play(false, FlxG.random.int(0, Std.int(pauseMusic.length / 2)));
		FlxG.sound.list.add(pauseMusic);

		FlxG.mouse.visible = true;

		// Extract BF & Dad health colors safely
		bfColor = getCharColor(PlayState.instance.boyfriend, 0xFF00E5FF);
		dadColor = getCharColor(PlayState.instance.dad, 0xFFFF4D8D);
		themeColor = bfColor;

		bgOverlay = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF050812);
		bgOverlay.alpha = 0;
		bgOverlay.scrollFactor.set();
		add(bgOverlay);

		leftPanel = new FlxSprite(18, 18).makeGraphic(470, FlxG.height - 36, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(leftPanel, 0, 0, 470, FlxG.height - 36, 30, 30, 0xFF0B1020, {thickness: 2, color: 0xFF283457});
		leftPanel.alpha = 0.92;
		leftPanel.scrollFactor.set();
		add(leftPanel);

		accentLine = new FlxSprite(18, 60).makeGraphic(6, FlxG.height - 120, themeColor);
		accentLine.scrollFactor.set();
		add(accentLine);

		titleTxt = new FlxText(48, 38, 410, "PAUSED", 38);
		titleTxt.setFormat(Paths.font("vcr.ttf"), 38, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		titleTxt.scrollFactor.set();
		add(titleTxt);

		var songLabel:String = PlayState.SONG.song.toUpperCase() + "  [" + Difficulty.getString().toUpperCase() + "]";
		songTxt = new FlxText(50, 86, 410, songLabel, 15);
		songTxt.setFormat(Paths.font("vcr.ttf"), 15, themeColor, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		songTxt.scrollFactor.set();
		add(songTxt);

		// Build rounded menu option pills
		var startY:Float = 136;
		var spacing:Float = (menuItems.length > 7) ? 62 : 70;
		for (i in 0...menuItems.length)
		{
			var oy:Float = startY + (i * spacing);

			var glow:FlxSprite = new FlxSprite(optBaseX - 3, oy - 3).makeGraphic(406, 56, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawRoundRect(glow, 0, 0, 406, 56, 24, 24, themeColor);
			glow.alpha = 0;
			glow.scrollFactor.set();
			add(glow);
			optGlows.push(glow);

			var bg:FlxSprite = new FlxSprite(optBaseX, oy).makeGraphic(400, 50, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawRoundRect(bg, 0, 0, 400, 50, 22, 22, 0xFF121830, {thickness: 2, color: 0xFF283457});
			bg.alpha = 0.85;
			bg.scrollFactor.set();
			add(bg);
			optBgs.push(bg);

			var txt:FlxText = new FlxText(optBaseX + 20, oy + 12, 360, getOptionLabel(menuItems[i]), 22);
			txt.setFormat(Paths.font("vcr.ttf"), 22, 0xFFD4DFF7, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			txt.scrollFactor.set();
			add(txt);
			optTexts.push(txt);
		}

		// Right-side Live Stats Card
		var cardX:Float = 540;
		var cardY:Float = 34;
		var cardW:Int = 690;
		var cardH:Int = 152;

		statCardGlow = new FlxSprite(cardX - 3, cardY - 3).makeGraphic(cardW + 6, cardH + 6, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(statCardGlow, 0, 0, cardW + 6, cardH + 6, 28, 28, themeColor);
		statCardGlow.alpha = 0.25;
		statCardGlow.scrollFactor.set();
		add(statCardGlow);

		statCardBg = new FlxSprite(cardX, cardY).makeGraphic(cardW, cardH, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(statCardBg, 0, 0, cardW, cardH, 26, 26, 0xFF0B1020, {thickness: 2, color: 0xFF283457});
		statCardBg.alpha = 0.90;
		statCardBg.scrollFactor.set();
		add(statCardBg);

		statHeader = new FlxText(cardX + 28, cardY + 18, cardW - 56, "LIVE STATS   •   [TAB] PREVIEW OPPONENT", 15);
		statHeader.setFormat(Paths.font("vcr.ttf"), 15, themeColor, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		statHeader.scrollFactor.set();
		add(statHeader);

		var accVal:Float = Math.round(PlayState.instance.ratingPercent * 1000) / 10;
		var hpVal:Int = Std.int(Math.max(0, Math.min(100, (PlayState.instance.health / 2) * 100)));

		statLine1 = new FlxText(cardX + 28, cardY + 52, cardW - 56,
			"SCORE: " + PlayState.instance.songScore + "     |     ACCURACY: " + accVal + "%", 22);
		statLine1.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		statLine1.scrollFactor.set();
		add(statLine1);

		statLine2 = new FlxText(cardX + 28, cardY + 94, cardW - 56,
			"MISSES: " + PlayState.instance.songMisses + "     |     HEALTH: " + hpVal + "%     |     DEATHS: " + PlayState.deathCounter, 18);
		statLine2.setFormat(Paths.font("vcr.ttf"), 18, 0xFFB8C4E0, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		statLine2.scrollFactor.set();
		add(statLine2);

		// Orbital Rings & Character Preview on Right
		var centerX:Float = 885;
		var centerY:Float = 435;

		orbitOuter = new FlxSprite(centerX - 180, centerY - 180).makeGraphic(360, 360, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(orbitOuter, 180, 180, 168, FlxColor.TRANSPARENT, {thickness: 3, color: 0xFFFFFFFF});
		FlxSpriteUtil.drawCircle(orbitOuter, 180, 12, 8, 0xFFFFFFFF);
		orbitOuter.alpha = 0.45;
		orbitOuter.scrollFactor.set();
		add(orbitOuter);

		orbitInner = new FlxSprite(centerX - 130, centerY - 130).makeGraphic(260, 260, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(orbitInner, 130, 130, 120, FlxColor.TRANSPARENT, {thickness: 2, color: 0xFFFFFFFF});
		orbitInner.alpha = 0.35;
		orbitInner.scrollFactor.set();
		add(orbitInner);

		charBF = createCharPreview(PlayState.instance.boyfriend, 740, charBaseY);
		charDad = createCharPreview(PlayState.instance.dad, 740, charBaseY - 15);
		if (charDad != null) charDad.alpha = 0;

		var hintTxt:FlxText = new FlxText(540, FlxG.height - 36, 690, "[UP/DOWN] Select   [ENTER / CLICK] Confirm   [TAB] Switch Preview   [ESC] Resume", 14);
		hintTxt.setFormat(Paths.font("vcr.ttf"), 14, 0xFF8C99BD, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hintTxt.scrollFactor.set();
		add(hintTxt);

		missingTextBG = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		missingTextBG.alpha = 0.6;
		missingTextBG.visible = false;
		missingTextBG.scrollFactor.set();
		add(missingTextBG);
		
		missingText = new FlxText(50, 0, FlxG.width - 100, '', 24);
		missingText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		missingText.scrollFactor.set();
		missingText.visible = false;
		add(missingText);

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		refreshTheme();
		changeSelection();

		super.create();
	}

	function getCharColor(char:Dynamic, fallback:FlxColor):FlxColor
	{
		try
		{
			if (char != null && char.healthColorArray != null && char.healthColorArray.length >= 3)
				return FlxColor.fromRGB(char.healthColorArray[0], char.healthColorArray[1], char.healthColorArray[2]);
		}
		catch(e:Dynamic) {}
		return fallback;
	}

	function createCharPreview(char:Dynamic, x:Float, y:Float):FlxSprite
	{
		try
		{
			if (char == null || char.imageFile == null) return null;
			var spr:FlxSprite = new FlxSprite(x, y);
			spr.frames = Paths.getSparrowAtlas(char.imageFile);
			if (spr.frames == null) return null;

			var idlePrefix:String = null;
			var idleFps:Int = 24;
			var anims:Array<Dynamic> = char.animationsArray;
			if (anims != null)
			{
				for (a in anims)
				{
					if (a.anim == 'idle' || a.anim == 'danceLeft')
					{
						idlePrefix = a.name;
						idleFps = (a.fps != null) ? a.fps : 24;
						break;
					}
				}
			}
			if (idlePrefix != null)
			{
				spr.animation.addByPrefix('idle', idlePrefix, idleFps, true);
				spr.animation.play('idle');
			}
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.scale.set(0.76, 0.76);
			spr.updateHitbox();
			spr.scrollFactor.set();
			add(spr);
			return spr;
		}
		catch(e:Dynamic) {}
		return null;
	}

	function getOptionLabel(id:String):String
	{
		switch(id)
		{
			case 'BOTPLAY': return 'BOTPLAY: ' + (PlayState.instance.cpuControlled ? 'ON' : 'OFF');
			case 'PRACTICE': return 'PRACTICE: ' + (PlayState.instance.practiceMode ? 'ON' : 'OFF');
			default: return id;
		}
	}

	function refreshTheme()
	{
		themeColor = previewDad ? dadColor : bfColor;
		accentLine.color = themeColor;
		songTxt.color = themeColor;
		statCardGlow.color = themeColor;
		statHeader.color = themeColor;
		orbitOuter.color = themeColor;
		orbitInner.color = themeColor;

		for (i in 0...optGlows.length)
			optGlows[i].color = themeColor;

		if (charBF != null) charBF.alpha = previewDad ? 0 : 1;
		if (charDad != null) charDad.alpha = previewDad ? 1 : 0;
	}

	function getPauseSong()
	{
		var formattedSongName:String = (songName != null ? Paths.formatToSongPath(songName) : '');
		var formattedPauseMusic:String = Paths.formatToSongPath(ClientPrefs.data.pauseMusic);
		if(formattedSongName == 'none' || (formattedSongName != 'none' && formattedPauseMusic == 'none')) return null;

		return (formattedSongName != '') ? formattedSongName : formattedPauseMusic;
	}

	override function update(elapsed:Float)
	{
		cantUnpause -= elapsed;
		animTimer += elapsed;

		if (pauseMusic.volume < 0.5)
			pauseMusic.volume += 0.01 * elapsed;

		if (introT < 1.0)
		{
			introT = Math.min(1.0, introT + elapsed * 4.5);
			bgOverlay.alpha = 0.72 * introT;
		}

		orbitOuter.angle += 18 * elapsed;
		orbitInner.angle -= 26 * elapsed;
		var bob:Float = Math.sin(animTimer * 2.5) * 6;
		if (charBF != null) charBF.y = charBaseY + bob;
		if (charDad != null) charDad.y = (charBaseY - 15) + bob;

		var speed:Float = Math.min(1, elapsed * 14);
		for (i in 0...optBgs.length)
		{
			var isSel:Bool = (i == curSelected);
			var targetX:Float = isSel ? (optBaseX + 18) : optBaseX;
			var nx:Float = FlxMath.lerp(optBgs[i].x, targetX, speed);
			optBgs[i].x = nx;
			optGlows[i].x = nx - 3;
			optTexts[i].x = nx + 20;
			optGlows[i].alpha = FlxMath.lerp(optGlows[i].alpha, isSel ? 0.45 : 0.0, speed);
			optTexts[i].color = isSel ? themeColor : 0xFFD4DFF7;
		}

		super.update(elapsed);

		if(controls.BACK)
		{
			FlxG.mouse.visible = false;
			close();
			return;
		}

		if(FlxG.keys.justPressed.F5)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			PlayState.nextReloadAll = true;
			MusicBeatState.resetState();
		}

		if(FlxG.keys.justPressed.TAB)
		{
			previewDad = !previewDad;
			refreshTheme();
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		}

		if (controls.UI_UP_P) changeSelection(-1);
		if (controls.UI_DOWN_P) changeSelection(1);

		// Mouse hover over options
		if (FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0)
		{
			for (i in 0...optBgs.length)
			{
				if (FlxG.mouse.overlaps(optBgs[i], cameras[0]))
				{
					if (curSelected != i)
					{
						curSelected = i;
						changeSelection();
					}
					break;
				}
			}
		}

		var clickedOption:Bool = (FlxG.mouse.justPressed && FlxG.mouse.overlaps(optBgs[curSelected], cameras[0]));
		if ((controls.ACCEPT || clickedOption) && (cantUnpause <= 0 || !controls.controllerMode))
		{
			var daSelected:String = menuItems[curSelected];
			switch (daSelected)
			{
				case 'RESUME':
					FlxG.mouse.visible = false;
					close();
				case 'RESTART':
					FlxG.mouse.visible = false;
					restartSong();
				case 'SKIP +15s':
					var targetTime:Float = Conductor.songPosition + 15000;
					if (targetTime < FlxG.sound.music.length - 1000)
					{
						PlayState.instance.clearNotesBefore(targetTime);
						PlayState.instance.setSongTime(targetTime);
					}
					FlxG.mouse.visible = false;
					close();
				case 'END SONG':
					FlxG.mouse.visible = false;
					close();
					PlayState.instance.notes.clear();
					PlayState.instance.unspawnNotes = [];
					PlayState.instance.finishSong(true);
				case 'BOTPLAY':
					PlayState.instance.cpuControlled = !PlayState.instance.cpuControlled;
					PlayState.changedDifficulty = true;
					PlayState.instance.botplayTxt.visible = PlayState.instance.cpuControlled;
					PlayState.instance.botplayTxt.alpha = 1;
					PlayState.instance.botplaySine = 0;
					optTexts[curSelected].text = getOptionLabel('BOTPLAY');
					FlxG.sound.play(Paths.sound('confirmMenu'), 0.4);
				case 'PRACTICE':
					PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
					PlayState.changedDifficulty = true;
					optTexts[curSelected].text = getOptionLabel('PRACTICE');
					FlxG.sound.play(Paths.sound('confirmMenu'), 0.4);
				case 'OPTIONS':
					FlxG.mouse.visible = false;
					PlayState.instance.paused = true;
					PlayState.instance.vocals.volume = 0;
					PlayState.instance.canResync = false;
					MusicBeatState.switchState(new OptionsState());
					if(ClientPrefs.data.pauseMusic != 'None')
					{
						FlxG.sound.playMusic(Paths.music(Paths.formatToSongPath(ClientPrefs.data.pauseMusic)), pauseMusic.volume);
						FlxTween.tween(FlxG.sound.music, {volume: 1}, 0.8);
						FlxG.sound.music.time = pauseMusic.time;
					}
					OptionsState.onPlayState = true;
				case 'EXIT TO MENU':
					FlxG.mouse.visible = false;
					#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end
					PlayState.deathCounter = 0;
					PlayState.seenCutscene = false;

					PlayState.instance.canResync = false;
					Mods.loadTopMod();
					if(PlayState.isStoryMode)
						MusicBeatState.switchState(new StoryMenuState());
					else 
						MusicBeatState.switchState(new FreeplayState());

					FlxG.sound.playMusic(Paths.music('freakyMenu'));
					PlayState.changedDifficulty = false;
					PlayState.chartingMode = false;
					FlxG.camera.followLerp = 0;
			}
		}
	}

	public static function restartSong(noTrans:Bool = false)
	{
		PlayState.instance.paused = true;
		FlxG.sound.music.volume = 0;
		PlayState.instance.vocals.volume = 0;

		if(noTrans)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
		}
		MusicBeatState.resetState();
	}

	override function destroy()
	{
		pauseMusic.destroy();
		super.destroy();
	}

	function changeSelection(change:Int = 0):Void
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, menuItems.length - 1);
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
	}
}
