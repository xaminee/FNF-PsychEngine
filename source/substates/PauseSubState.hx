package substates;

import backend.WeekData;
import backend.Highscore;
import backend.Song;

import flixel.addons.transition.FlxTransitionableState;
import flixel.util.FlxSpriteUtil;
import flixel.util.FlxStringUtil;

import states.StoryMenuState;
import states.FreeplayState;
import options.OptionsState;
import objects.Character;

class PauseSubState extends MusicBeatSubstate
{
	public static var songName:String = null;

	// Arcade / Freeplay-matched Palette (Lightweight, no shaders)
	static inline var COL_BG:Int       = 0xFF141122;
	static inline var COL_PANEL:Int    = 0xFF1C1830;
	static inline var COL_CARD:Int     = 0xFF282242;
	static inline var COL_PURPLE:Int   = 0xFF5B2EFF;
	static inline var COL_PINK:Int     = 0xFFFF2AA8;
	static inline var COL_CYAN:Int     = 0xFF00E5FF;
	static inline var COL_YELLOW:Int   = 0xFFFFE600;
	static inline var COL_RED:Int      = 0xFFFF2A55;
	static inline var COL_GREEN:Int    = 0xFF2AFF88;
	static inline var COL_MUTED:Int    = 0xFF6A738B;

	var grpShadows:FlxTypedGroup<FlxSprite>;
	var grpCards:FlxTypedGroup<FlxSprite>;
	var grpMenuShit:FlxTypedGroup<FlxText>;
	var menuItems:Array<String> = [];
	var menuItemsOG:Array<String> = ['Resume', 'Restart Song', 'Switch', 'Change Difficulty', 'Options', 'Exit to menu'];
	var difficultyChoices:Array<String> = [];
	var curSelected:Int = 0;

	var pauseMusic:FlxSound;
	var sideBadgeTxt:FlxText;
	var practiceText:FlxText;
	var chartingText:FlxText;

	// Single-Character Preview (Right Side)
	var previewChar:Character = null;
	var isSwapping:Bool = false;

	// Bottom-Left Round Chart Editor Button
	var chartBtnBg:FlxSprite;
	var chartBtnTxt:FlxText;
	var chartBtnBaseX:Float = 28;
	var chartBtnBaseY:Float = 0;

	var cantUnpause:Float = 0.12;
	var skipTimeText:FlxText;
	var skipTimeTracker:FlxText;
	var curTime:Float = Math.max(0, Conductor.songPosition);

	public function new()
	{
		super();
	}

	override function create()
	{
		// Critical for 60 FPS on Pentium 2117U: stop PlayState from drawing behind PauseSubState
		if (PlayState.instance != null)
			PlayState.instance.persistentDraw = false;

		if (Difficulty.list.length < 2)
			menuItemsOG.remove('Change Difficulty');

		if (PlayState.chartingMode)
		{
			menuItemsOG.insert(2, 'Leave Charting Mode');
			var num:Int = 0;
			if (!PlayState.instance.startingSong)
			{
				num = 1;
				menuItemsOG.insert(3, 'Skip Time');
			}
			menuItemsOG.insert(3 + num, 'End Song');
			menuItemsOG.insert(4 + num, 'Toggle Practice Mode');
			menuItemsOG.insert(5 + num, 'Toggle Botplay');
		}
		menuItems = menuItemsOG;

		for (i in 0...Difficulty.list.length)
			difficultyChoices.push(Difficulty.getString(i));
		difficultyChoices.push('BACK');

		// Pause Music
		pauseMusic = new FlxSound();
		try
		{
			var pauseSong:String = getPauseSong();
			if (pauseSong != null) pauseMusic.loadEmbedded(Paths.music(pauseSong), true, true);
		}
		catch (e:Dynamic) {}
		pauseMusic.volume = 0;
		pauseMusic.play(false, FlxG.random.int(0, Std.int(pauseMusic.length / 2)));
		FlxG.sound.list.add(pauseMusic);

		var aa:Bool = ClientPrefs.data.antialiasing;

		// Solid Lightweight Arcade Background
		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, COL_BG);
		bg.alpha = 0;
		bg.scrollFactor.set();
		add(bg);
		FlxTween.tween(bg, {alpha: 1}, 0.18, {ease: FlxEase.quartOut});

		// Left Sidebar Panel
		var sidePanel:FlxSprite = new FlxSprite(0, 0).makeGraphic(510, FlxG.height, COL_PANEL);
		sidePanel.scrollFactor.set();
		add(sidePanel);

		var accentStripe:FlxSprite = new FlxSprite(506, 0).makeGraphic(5, FlxG.height, COL_PINK);
		accentStripe.scrollFactor.set();
		add(accentStripe);

		// Song Metadata (Top Left, below FPS counter!)
		var levelInfo:FlxText = new FlxText(28, 46, 460, PlayState.SONG.song.toUpperCase(), 28);
		levelInfo.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		levelInfo.borderSize = 2;
		levelInfo.scrollFactor.set();
		add(levelInfo);

		var levelDifficulty:FlxText = new FlxText(28, 80, 460, Difficulty.getString().toUpperCase(), 19);
		levelDifficulty.setFormat(Paths.font("vcr.ttf"), 19, COL_CYAN, LEFT);
		levelDifficulty.scrollFactor.set();
		add(levelDifficulty);

		var blueballedTxt:FlxText = new FlxText(28, 104, 460, "BLUEBALLED: " + PlayState.deathCounter, 17);
		blueballedTxt.setFormat(Paths.font("vcr.ttf"), 17, 0xFFB8C0D8, LEFT);
		blueballedTxt.scrollFactor.set();
		add(blueballedTxt);

		sideBadgeTxt = new FlxText(28, 128, 460, "", 15);
		sideBadgeTxt.setFormat(Paths.font("vcr.ttf"), 15, COL_GREEN, LEFT);
		sideBadgeTxt.scrollFactor.set();
		add(sideBadgeTxt);
		updateSideBadge();

		practiceText = new FlxText(28, 150, 460, "PRACTICE MODE", 15);
		practiceText.setFormat(Paths.font("vcr.ttf"), 15, COL_YELLOW, LEFT);
		practiceText.scrollFactor.set();
		practiceText.visible = PlayState.instance.practiceMode;
		add(practiceText);

		chartingText = new FlxText(28, 168, 460, "CHARTING MODE", 15);
		chartingText.setFormat(Paths.font("vcr.ttf"), 15, COL_PURPLE, LEFT);
		chartingText.scrollFactor.set();
		chartingText.visible = PlayState.chartingMode;
		add(chartingText);

		// Arcade Tilted Card Groups
		grpShadows = new FlxTypedGroup<FlxSprite>();
		add(grpShadows);

		grpCards = new FlxTypedGroup<FlxSprite>();
		add(grpCards);

		grpMenuShit = new FlxTypedGroup<FlxText>();
		add(grpMenuShit);

		// Single Character Preview on Right Side
		spawnPreviewChar(false);

		regenMenu();

		// Bottom-Left Round Chart Editor Button
		chartBtnBaseY = FlxG.height - 80;
		chartBtnBg = new FlxSprite(chartBtnBaseX, chartBtnBaseY).makeGraphic(58, 58, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(chartBtnBg, 29, 29, 27, COL_CARD, {thickness: 2.5, color: COL_CYAN});
		chartBtnBg.antialiasing = aa;
		chartBtnBg.scrollFactor.set();
		add(chartBtnBg);

		chartBtnTxt = new FlxText(chartBtnBaseX, chartBtnBaseY + 19, 58, "CHART", 14);
		chartBtnTxt.setFormat(Paths.font("vcr.ttf"), 14, COL_CYAN, CENTER);
		chartBtnTxt.scrollFactor.set();
		add(chartBtnTxt);

		FlxG.mouse.visible = true;
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		super.create();
	}

	function getPauseSong():String
	{
		var formattedSongName:String = (songName != null ? Paths.formatToSongPath(songName) : '');
		var formattedPauseMusic:String = Paths.formatToSongPath(ClientPrefs.data.pauseMusic);
		if (formattedSongName == 'none' || (formattedSongName != '' && formattedPauseMusic == 'none')) return null;
		return (formattedSongName != '') ? formattedSongName : formattedPauseMusic;
	}

	function updateSideBadge():Void
	{
		if (sideBadgeTxt == null || PlayState.instance == null) return;
		var playingOpp:Bool = PlayState.instance.playAsOpponent;
		var locked:Bool = PlayState.instance.firstNoteHit;
		var sideName:String = playingOpp ? "OPPONENT (LEFT)" : "BOYFRIEND (RIGHT)";
		sideBadgeTxt.text = "SIDE: " + sideName + (locked ? " [LOCKED]" : "");
		sideBadgeTxt.color = playingOpp ? COL_RED : COL_GREEN;
	}

	function spawnPreviewChar(animateIn:Bool):Void
	{
		if (PlayState.instance == null) return;

		var isOpp:Bool = PlayState.instance.playAsOpponent;
		var charName:String = 'bf';
		if (isOpp && PlayState.instance.dad != null)
			charName = PlayState.instance.dad.curCharacter;
		else if (!isOpp && PlayState.instance.boyfriend != null)
			charName = PlayState.instance.boyfriend.curCharacter;

		try
		{
			var newChar = new Character(0, 0, charName, !isOpp);
			if (isOpp) newChar.flipX = !charName.startsWith('bf') ? !newChar.flipX : newChar.flipX;

			var targetHeight:Float = 430;
			var ratio:Float = targetHeight / Math.max(1, newChar.height);
			if (ratio > 1.0) ratio = 1.0;
			newChar.scale.set(ratio, ratio);
			newChar.updateHitbox();

			var destX:Float = 530 + (FlxG.width - 530 - newChar.width) * 0.5;
			var destY:Float = FlxG.height - newChar.height - 45;
			if (destY < 50) destY = 50;

			newChar.scrollFactor.set();
			var idx:Int = members.indexOf(grpShadows);
			insert(idx > 0 ? idx : members.length, newChar);
			newChar.dance();

			if (animateIn)
			{
				newChar.x = destX + 420;
				newChar.y = destY;
				newChar.alpha = 0;
				FlxTween.tween(newChar, {x: destX, alpha: 1}, 0.28, {
					ease: FlxEase.expoOut,
					onComplete: function(_) { isSwapping = false; }
				});
			}
			else
			{
				newChar.x = destX;
				newChar.y = destY;
			}

			previewChar = newChar;
		}
		catch (e:Dynamic)
		{
			trace('PauseSubState: Could not spawn preview character ($charName): $e');
			isSwapping = false;
		}
	}

	function triggerSwapAnimation():Void
	{
		if (isSwapping) return;
		isSwapping = true;

		if (previewChar != null)
		{
			var oldChar:Character = previewChar;
			previewChar = null;
			FlxTween.tween(oldChar, {x: oldChar.x + 420, alpha: 0}, 0.2, {
				ease: FlxEase.backIn,
				onComplete: function(_)
				{
					remove(oldChar, true);
					oldChar.destroy();
				}
			});
		}

		spawnPreviewChar(true);
	}

	override function update(elapsed:Float)
	{
		cantUnpause -= elapsed;
		if (pauseMusic != null && pauseMusic.volume < 0.5)
			pauseMusic.volume += 0.01 * elapsed;

		super.update(elapsed);

		if (controls.BACK)
		{
			if (menuItems == difficultyChoices)
			{
				menuItems = menuItemsOG;
				regenMenu();
			}
			else if (cantUnpause <= 0)
			{
				close();
				return;
			}
		}

		if (menuItems.length > 0 && menuItems[curSelected] == 'Skip Time')
			updateSkipTimeText();

		var upP:Bool = controls.UI_UP_P;
		var downP:Bool = controls.UI_DOWN_P;
		var accepted:Bool = controls.ACCEPT;

		if (upP) changeSelection(-1);
		if (downP) changeSelection(1);

		// Mouse Hover & Click on Tilted Cards
		for (i in 0...grpCards.length)
		{
			var card:FlxSprite = grpCards.members[i];
			if (card != null && FlxG.mouse.overlaps(card, cameras[0]))
			{
				if (FlxG.mouse.deltaX != 0 || FlxG.mouse.deltaY != 0)
				{
					if (curSelected != i)
					{
						curSelected = i;
						changeSelection(0);
					}
				}
				if (FlxG.mouse.justPressed)
					accepted = true;
			}
		}

		// Bottom-Left Round Chart Editor Button
		if (chartBtnBg != null && FlxG.mouse.overlaps(chartBtnBg, cameras[0]))
		{
			chartBtnBg.scale.set(1.08, 1.08);
			chartBtnTxt.scale.set(1.08, 1.08);
			if (FlxG.mouse.justPressed && cantUnpause <= 0)
			{
				FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
				PlayState.instance.openChartEditor();
				return;
			}
		}
		else if (chartBtnBg != null)
		{
			chartBtnBg.scale.set(1.0, 1.0);
			chartBtnTxt.scale.set(1.0, 1.0);
		}

		if (menuItems[curSelected] == 'Skip Time')
		{
			if (controls.UI_LEFT_P)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
				curTime -= 1000;
				holdTime = 0;
			}
			if (controls.UI_RIGHT_P)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
				curTime += 1000;
				holdTime = 0;
			}

			if (controls.UI_LEFT || controls.UI_RIGHT)
			{
				holdTime += elapsed;
				if (holdTime > 0.5)
					curTime += 45000 * elapsed * (controls.UI_LEFT ? -1 : 1);

				if (curTime >= FlxG.sound.music.length) curTime -= FlxG.sound.music.length;
				else if (curTime < 0) curTime += FlxG.sound.music.length;
				updateSkipTimeText();
			}
		}

		if (accepted && (cantUnpause <= 0 || !controls.controllerMode))
		{
			if (menuItems == difficultyChoices)
			{
				if (menuItems.length - 1 != curSelected && difficultyChoices.contains(menuItems[curSelected]))
				{
					var name:String = PlayState.SONG.song;
					var poop = Highscore.formatSong(name, curSelected);
					PlayState.SONG = Song.loadFromJson(poop, name);
					PlayState.storyDifficulty = curSelected;
					MusicBeatState.resetState();
					FlxG.sound.music.volume = 0;
					PlayState.changedDifficulty = true;
					PlayState.chartingMode = false;
					return;
				}
				menuItems = menuItemsOG;
				regenMenu();
				return;
			}

			var daSelected:String = menuItems[curSelected];
			switch (daSelected)
			{
				case "Resume":
					close();
				case 'Change Difficulty':
					menuItems = difficultyChoices;
					deleteSkipTimeText();
					regenMenu();
				case 'Toggle Practice Mode':
					PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
					PlayState.changedDifficulty = true;
					practiceText.visible = PlayState.instance.practiceMode;
				case 'Switch':
					if (PlayState.instance != null && PlayState.instance.firstNoteHit)
					{
						FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
						var lockCard = grpCards.members[curSelected];
						if (lockCard != null)
						{
							FlxTween.cancelTweensOf(lockCard);
							lockCard.x = 38;
							FlxTween.tween(lockCard, {x: 28}, 0.15, {ease: FlxEase.elasticOut});
						}
					}
					else if (PlayState.instance != null && PlayState.instance.togglePlayAsOpponent())
					{
						FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
						updateSideBadge();
						refreshSwitchLabel();
						triggerSwapAnimation();
					}
				case "Restart Song":
					restartSong();
				case "Leave Charting Mode":
					restartSong();
					PlayState.chartingMode = false;
				case 'Skip Time':
					if (curTime < Conductor.songPosition)
					{
						PlayState.startOnTime = curTime;
						restartSong(true);
					}
					else
					{
						if (curTime != Conductor.songPosition)
						{
							PlayState.instance.clearNotesBefore(curTime);
							PlayState.instance.setSongTime(curTime);
						}
						close();
					}
				case 'End Song':
					close();
					PlayState.instance.notes.clear();
					PlayState.instance.unspawnNotes = [];
					PlayState.instance.finishSong(true);
				case 'Toggle Botplay':
					PlayState.instance.cpuControlled = !PlayState.instance.cpuControlled;
					PlayState.changedDifficulty = true;
					PlayState.instance.botplayTxt.visible = PlayState.instance.cpuControlled;
					PlayState.instance.botplayTxt.alpha = 1;
					PlayState.instance.botplaySine = 0;
				case 'Options':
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
				case "Exit to menu":
					#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end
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
	}

	var holdTime:Float = 0;

	function deleteSkipTimeText():Void
	{
		if (skipTimeText != null)
		{
			skipTimeText.kill();
			remove(skipTimeText);
			skipTimeText.destroy();
		}
		skipTimeText = null;
		skipTimeTracker = null;
	}

	public static function restartSong(noTrans:Bool = false):Void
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
		FlxG.mouse.visible = false;
		if (pauseMusic != null) pauseMusic.destroy();
		super.destroy();
	}

	function changeSelection(change:Int = 0):Void
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, menuItems.length - 1);
		if (change != 0) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		for (i in 0...grpMenuShit.length)
		{
			var item:FlxText = grpMenuShit.members[i];
			var card:FlxSprite = grpCards.members[i];
			var shadow:FlxSprite = grpShadows.members[i];
			if (item == null || card == null || shadow == null) continue;

			var isSwitchLocked:Bool = (menuItems[i] == 'Switch' && PlayState.instance != null && PlayState.instance.firstNoteHit);
			var selected:Bool = (i == curSelected);

			var targetX:Float = selected ? 40 : 28;
			card.x = targetX;
			shadow.x = targetX + 6;
			item.x = targetX + 18;

			if (isSwitchLocked)
			{
				card.color = 0xFF1A1B26;
				shadow.color = 0xFF282A3A;
				card.alpha = 0.6;
				item.alpha = 0.45;
				item.color = COL_MUTED;
			}
			else if (selected)
			{
				card.color = COL_PURPLE;
				shadow.color = COL_PINK;
				card.alpha = 1.0;
				item.alpha = 1.0;
				item.color = COL_YELLOW;
			}
			else
			{
				card.color = COL_CARD;
				shadow.color = 0xFF121020;
				card.alpha = 0.88;
				item.alpha = 0.85;
				item.color = FlxColor.WHITE;
			}

			if (selected && item == skipTimeTracker)
			{
				curTime = Math.max(0, Conductor.songPosition);
				updateSkipTimeText();
			}
		}
	}

	function getSwitchLabel():String
	{
		if (PlayState.instance == null) return "SWITCH";
		if (PlayState.instance.firstNoteHit) return "SWITCH: LOCKED";
		return PlayState.instance.playAsOpponent ? "SWITCH: OPP -> BF" : "SWITCH: BF -> OPP";
	}

	function refreshSwitchLabel():Void
	{
		for (i in 0...menuItems.length)
		{
			if (menuItems[i] == 'Switch' && i < grpMenuShit.length)
			{
				grpMenuShit.members[i].text = getSwitchLabel();
			}
		}
		changeSelection(0);
	}

	function regenMenu():Void
	{
		while (grpMenuShit.length > 0) { var o = grpMenuShit.members[0]; o.kill(); grpMenuShit.remove(o, true); o.destroy(); }
		while (grpCards.length > 0) { var o = grpCards.members[0]; o.kill(); grpCards.remove(o, true); o.destroy(); }
		while (grpShadows.length > 0) { var o = grpShadows.members[0]; o.kill(); grpShadows.remove(o, true); o.destroy(); }

		var aa:Bool = ClientPrefs.data.antialiasing;
		var startY:Float = 198;
		var cardH:Int = menuItems.length > 7 ? 38 : 48;
		var spacing:Float = menuItems.length > 7 ? 48 : 60;
		var cardW:Int = 420;

		for (i in 0...menuItems.length)
		{
			var cy:Float = startY + i * spacing;

			var shadow:FlxSprite = new FlxSprite(34, cy + 5).makeGraphic(cardW, cardH, FlxColor.WHITE);
			shadow.angle = -2.2;
			shadow.antialiasing = aa;
			shadow.scrollFactor.set();
			grpShadows.add(shadow);

			var card:FlxSprite = new FlxSprite(28, cy).makeGraphic(cardW, cardH, FlxColor.WHITE);
			card.angle = -2.2;
			card.antialiasing = aa;
			card.scrollFactor.set();
			grpCards.add(card);

			var label:String = (menuItems[i] == 'Switch') ? getSwitchLabel() : menuItems[i].toUpperCase();
			var txtSize:Int = menuItems.length > 7 ? 20 : 24;
			var item = new FlxText(46, cy + (cardH - txtSize) * 0.5 - 2, cardW - 30, label, txtSize);
			item.setFormat(Paths.font("vcr.ttf"), txtSize, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			item.borderSize = 2;
			item.angle = -2.2;
			item.antialiasing = aa;
			item.scrollFactor.set();
			grpMenuShit.add(item);

			if (menuItems[i] == 'Skip Time')
			{
				skipTimeText = new FlxText(280, cy + (cardH - 20) * 0.5 - 1, 150, '', 20);
				skipTimeText.setFormat(Paths.font("vcr.ttf"), 20, COL_CYAN, RIGHT);
				skipTimeText.angle = -2.2;
				skipTimeText.scrollFactor.set();
				skipTimeTracker = item;
				add(skipTimeText);
				updateSkipTimeText();
			}
		}
		curSelected = 0;
		changeSelection();
	}

	function updateSkipTimeText():Void
	{
		if (skipTimeText == null) return;
		skipTimeText.text = FlxStringUtil.formatTime(Math.max(0, Math.floor(curTime / 1000)), false) + ' / ' + FlxStringUtil.formatTime(Math.max(0, Math.floor(FlxG.sound.music.length / 1000)), false);
	}
}
