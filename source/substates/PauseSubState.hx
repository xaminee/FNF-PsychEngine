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

	// Theme Palette (Lightweight Arcade / Lab Dark)
	static inline var COL_BG:Int     = 0xFF0E1017;
	static inline var COL_PANEL:Int  = 0xFF171B26;
	static inline var COL_CARD:Int   = 0xFF232838;
	static inline var COL_CYAN:Int   = 0xFF00E5FF;
	static inline var COL_PURPLE:Int = 0xFF6C3BFF;
	static inline var COL_RED:Int    = 0xFFFF2A55;
	static inline var COL_GREEN:Int  = 0xFF2AFF88;
	static inline var COL_MUTED:Int  = 0xFF6A738B;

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
	var previewTargetX:Float = 830;
	var previewTargetY:Float = 150;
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
		// Critical for Pentium 2117U 60 FPS: stop PlayState from drawing behind PauseSubState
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

		// Solid Lightweight Background
		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, COL_BG);
		bg.alpha = 0;
		bg.scrollFactor.set();
		add(bg);
		FlxTween.tween(bg, {alpha: 1}, 0.2, {ease: FlxEase.quartOut});

		// Left Sidebar Accent Panel
		var sidePanel:FlxSprite = new FlxSprite(0, 0).makeGraphic(490, FlxG.height, COL_PANEL);
		sidePanel.scrollFactor.set();
		add(sidePanel);

		var accentStripe:FlxSprite = new FlxSprite(486, 0).makeGraphic(4, FlxG.height, COL_CYAN);
		accentStripe.alpha = 0.75;
		accentStripe.scrollFactor.set();
		add(accentStripe);

		// Song Metadata (Top Left)
		var levelInfo:FlxText = new FlxText(28, 22, 440, PlayState.SONG.song.toUpperCase(), 30);
		levelInfo.setFormat(Paths.font("vcr.ttf"), 30, FlxColor.WHITE, LEFT);
		levelInfo.scrollFactor.set();
		add(levelInfo);

		var levelDifficulty:FlxText = new FlxText(28, 58, 440, Difficulty.getString().toUpperCase(), 20);
		levelDifficulty.setFormat(Paths.font("vcr.ttf"), 20, COL_CYAN, LEFT);
		levelDifficulty.scrollFactor.set();
		add(levelDifficulty);

		var blueballedTxt:FlxText = new FlxText(28, 84, 440, "BLUEBALLED: " + PlayState.deathCounter, 18);
		blueballedTxt.setFormat(Paths.font("vcr.ttf"), 18, 0xFFB0B8CC, LEFT);
		blueballedTxt.scrollFactor.set();
		add(blueballedTxt);

		sideBadgeTxt = new FlxText(28, 110, 440, "", 16);
		sideBadgeTxt.setFormat(Paths.font("vcr.ttf"), 16, COL_GREEN, LEFT);
		sideBadgeTxt.scrollFactor.set();
		add(sideBadgeTxt);
		updateSideBadge();

		practiceText = new FlxText(28, 134, 440, "PRACTICE MODE", 16);
		practiceText.setFormat(Paths.font("vcr.ttf"), 16, 0xFFFFE600, LEFT);
		practiceText.scrollFactor.set();
		practiceText.visible = PlayState.instance.practiceMode;
		add(practiceText);

		chartingText = new FlxText(28, 154, 440, "CHARTING MODE", 16);
		chartingText.setFormat(Paths.font("vcr.ttf"), 16, COL_PURPLE, LEFT);
		chartingText.scrollFactor.set();
		chartingText.visible = PlayState.chartingMode;
		add(chartingText);

		// Single Character Preview on Right Side
		spawnPreviewChar(false);

		// Menu Group
		grpMenuShit = new FlxTypedGroup<FlxText>();
		add(grpMenuShit);
		regenMenu();

		// Bottom-Left Round Chart Editor Button
		chartBtnBaseY = FlxG.height - 88;
		chartBtnBg = new FlxSprite(chartBtnBaseX, chartBtnBaseY).makeGraphic(64, 64, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(chartBtnBg, 32, 32, 30, COL_CARD, {thickness: 2.5, color: COL_CYAN});
		chartBtnBg.scrollFactor.set();
		add(chartBtnBg);

		chartBtnTxt = new FlxText(chartBtnBaseX, chartBtnBaseY + 21, 64, "CHART", 15);
		chartBtnTxt.setFormat(Paths.font("vcr.ttf"), 15, COL_CYAN, CENTER);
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
			if (isOpp) newChar.flipX = !newChar.flipX;

			var targetHeight:Float = 430;
			var ratio:Float = targetHeight / Math.max(1, newChar.height);
			if (ratio > 1.0) ratio = 1.0;
			newChar.scale.set(ratio, ratio);
			newChar.updateHitbox();

			var destX:Float = 530 + (FlxG.width - 530 - newChar.width) * 0.5;
			var destY:Float = FlxG.height - newChar.height - 45;
			if (destY < 50) destY = 50;

			newChar.scrollFactor.set();
			insert(members.indexOf(grpMenuShit) > 0 ? members.indexOf(grpMenuShit) : members.length, newChar);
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

		// Mouse Hover & Click on Menu Items
		for (i in 0...grpMenuShit.length)
		{
			var item:FlxText = grpMenuShit.members[i];
			if (item != null && FlxG.mouse.overlaps(item, cameras[0]))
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
						var lockItem = grpMenuShit.members[curSelected];
						if (lockItem != null)
						{
							FlxTween.cancelTweensOf(lockItem);
							lockItem.x = 38;
							FlxTween.tween(lockItem, {x: 28}, 0.15, {ease: FlxEase.elasticOut});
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
			if (item == null) continue;

			var isSwitchLocked:Bool = (menuItems[i] == 'Switch' && PlayState.instance != null && PlayState.instance.firstNoteHit);
			var selected:Bool = (i == curSelected);

			item.alpha = selected ? 1.0 : (isSwitchLocked ? 0.45 : 0.65);
			item.color = isSwitchLocked ? COL_MUTED : (selected ? COL_CYAN : FlxColor.WHITE);
			item.x = selected ? 42 : 28;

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
		for (i in 0...grpMenuShit.length)
		{
			var obj = grpMenuShit.members[0];
			obj.kill();
			grpMenuShit.remove(obj, true);
			obj.destroy();
		}

		var startY:Float = 195;
		var spacing:Float = menuItems.length > 7 ? 42 : 52;

		for (i in 0...menuItems.length)
		{
			var label:String = (menuItems[i] == 'Switch') ? getSwitchLabel() : menuItems[i].toUpperCase();
			var item = new FlxText(28, startY + i * spacing, 430, label, 28);
			item.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, LEFT);
			item.scrollFactor.set();
			grpMenuShit.add(item);

			if (menuItems[i] == 'Skip Time')
			{
				skipTimeText = new FlxText(290, startY + i * spacing + 4, 170, '', 22);
				skipTimeText.setFormat(Paths.font("vcr.ttf"), 22, COL_CYAN, RIGHT);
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
