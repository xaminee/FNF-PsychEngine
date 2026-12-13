package states;

import backend.PlayableChar;
import backend.WeekData;
import backend.Highscore;
import backend.Song;

import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxGridOverlay;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;

import objects.MenuItem;
import objects.MenuCharacter;

import options.GameplayChangersSubstate;
import substates.ResetScoreSubState;

class StoryMenuState extends MusicBeatState
{
	public static var weekCompleted:Map<String, Bool> = new Map<String, Bool>();

	// Arcade Palette
	static inline var COL_BG_1:Int     = 0xFF12081F;
	static inline var COL_BG_2:Int     = 0xFF1A0D2E;
	static inline var COL_PURPLE:Int   = 0xFF5B2EFF;
	static inline var COL_PINK:Int     = 0xFFFF2AA8;
	static inline var COL_CYAN:Int     = 0xFF00F0FF;
	static inline var COL_YELLOW:Int   = 0xFFFFE600;
	static inline var COL_DARK:Int     = 0xFF160B28;

	var scoreText:FlxText;

	private static var lastDifficultyName:String = '';
	var curDifficulty:Int = 1;

	var txtWeekTitle:FlxText;
	var bgSprite:FlxSprite;

	private static var curWeek:Int = 0;

	var txtTracklist:FlxText;

	var grpWeekText:FlxTypedGroup<MenuItem>;
	var grpWeekCharacters:FlxTypedGroup<MenuCharacter>;
	var grpLocks:FlxTypedGroup<FlxSprite>;

	var difficultySelectors:FlxGroup;
	var sprDifficulty:FlxSprite;
	var leftArrow:FlxSprite;
	var rightArrow:FlxSprite;

	var leftArrowHitArea:FlxSprite;
	var rightArrowHitArea:FlxSprite;

	var loadedWeeks:Array<WeekData> = [];

	var checkerBg:FlxBackdrop;
	var stageFrameShadow:FlxSprite;
	var stageFrameBorder:FlxSprite;
	var tracksCardShadow:FlxSprite;
	var tracksCardBg:FlxSprite;
	var diffCardShadow:FlxSprite;
	var diffCardBg:FlxSprite;
	var weekCardShadow:FlxSprite;
	var weekCardBg:FlxSprite;
	var scorePillShadow:FlxSprite;
	var scorePillBg:FlxSprite;

	var intendedScore:Int = 0;
	var lerpScore:Int = 0;
	var movedBack:Bool = false;
	var selectedWeek:Bool = false;
	var stopspamming:Bool = false;

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
		if (curWeek >= WeekData.weeksList.length) curWeek = 0;
		persistentUpdate = persistentDraw = true;

		var aa:Bool = ClientPrefs.data.antialiasing;

		// 1. Arcade Checkerboard Background
		var bgSolid = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, COL_BG_1);
		add(bgSolid);

		checkerBg = new FlxBackdrop(FlxGridOverlay.createGrid(64, 64, 128, 128, true, COL_BG_2, 0x0));
		checkerBg.velocity.set(24, 24);
		checkerBg.antialiasing = aa;
		add(checkerBg);

		// 2. Top Header Pill ("STORY MODE")
		var headerShadow = new FlxSprite(26, 18).makeGraphic(280, 46, FlxColor.WHITE);
		headerShadow.color = COL_PINK;
		headerShadow.angle = -1.5;
		headerShadow.antialiasing = aa;
		add(headerShadow);

		var headerBg = new FlxSprite(20, 12).makeGraphic(280, 46, FlxColor.WHITE);
		headerBg.color = COL_PURPLE;
		headerBg.angle = -1.5;
		headerBg.antialiasing = aa;
		add(headerBg);

		var headerTxt = new FlxText(20, 18, 280, "STORY MODE", 26);
		headerTxt.setFormat(Paths.font("vcr.ttf"), 26, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		headerTxt.borderSize = 2;
		headerTxt.angle = -1.5;
		headerTxt.antialiasing = aa;
		add(headerTxt);

		// 3. Week Title + Score Pill (Top Right)
		scorePillShadow = new FlxSprite(FlxG.width - 434, 18).makeGraphic(410, 56, FlxColor.WHITE);
		scorePillShadow.color = COL_YELLOW;
		scorePillShadow.angle = -1.2;
		scorePillShadow.antialiasing = aa;
		add(scorePillShadow);

		scorePillBg = new FlxSprite(FlxG.width - 440, 12).makeGraphic(410, 56, FlxColor.WHITE);
		scorePillBg.color = COL_DARK;
		scorePillBg.angle = -1.2;
		scorePillBg.antialiasing = aa;
		add(scorePillBg);

		scoreText = new FlxText(FlxG.width - 432, 16, 394, "WEEK SCORE: 0", 20);
		scoreText.setFormat(Paths.font("vcr.ttf"), 20, COL_YELLOW, RIGHT);
		scoreText.antialiasing = aa;
		add(scoreText);

		txtWeekTitle = new FlxText(FlxG.width - 432, 40, 394, "", 18);
		txtWeekTitle.setFormat(Paths.font("vcr.ttf"), 18, COL_CYAN, RIGHT);
		txtWeekTitle.antialiasing = aa;
		add(txtWeekTitle);

		// 4. Stage Preview Frame (Center-Top)
		stageFrameShadow = new FlxSprite(32, 78).makeGraphic(FlxG.width - 56, 386, FlxColor.WHITE);
		stageFrameShadow.color = COL_CYAN;
		stageFrameShadow.antialiasing = aa;
		add(stageFrameShadow);

		stageFrameBorder = new FlxSprite(24, 70).makeGraphic(FlxG.width - 56, 386, FlxColor.WHITE);
		stageFrameBorder.color = COL_PINK;
		stageFrameBorder.antialiasing = aa;
		add(stageFrameBorder);

		var bgYellow = new FlxSprite(30, 76).makeGraphic(FlxG.width - 68, 374, 0xFFF9CF51);
		bgYellow.antialiasing = aa;
		add(bgYellow);

		bgSprite = new FlxSprite(30, 76);
		bgSprite.antialiasing = aa;

		// 5. Bottom Cards (Tracks | Week Selector | Difficulty)
		// Left: Tracks Card
		tracksCardShadow = new FlxSprite(30, 480).makeGraphic(340, 178, FlxColor.WHITE);
		tracksCardShadow.color = COL_CYAN;
		tracksCardShadow.angle = -1.2;
		tracksCardShadow.antialiasing = aa;
		add(tracksCardShadow);

		tracksCardBg = new FlxSprite(24, 474).makeGraphic(340, 178, FlxColor.WHITE);
		tracksCardBg.color = COL_DARK;
		tracksCardBg.angle = -1.2;
		tracksCardBg.antialiasing = aa;
		add(tracksCardBg);

		var tracksHeader = new FlxText(24, 482, 340, "TRACKS", 22);
		tracksHeader.setFormat(Paths.font("vcr.ttf"), 22, COL_PINK, CENTER);
		tracksHeader.angle = -1.2;
		tracksHeader.antialiasing = aa;
		add(tracksHeader);

		txtTracklist = new FlxText(34, 514, 320, "", 20);
		txtTracklist.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER);
		txtTracklist.antialiasing = aa;
		add(txtTracklist);

		// Center: Week Banner Card
		weekCardShadow = new FlxSprite(396, 480).makeGraphic(488, 178, FlxColor.WHITE);
		weekCardShadow.color = COL_YELLOW;
		weekCardShadow.angle = -0.8;
		weekCardShadow.antialiasing = aa;
		add(weekCardShadow);

		weekCardBg = new FlxSprite(390, 474).makeGraphic(488, 178, FlxColor.WHITE);
		weekCardBg.color = COL_PURPLE;
		weekCardBg.angle = -0.8;
		weekCardBg.antialiasing = aa;
		add(weekCardBg);

		grpWeekText = new FlxTypedGroup<MenuItem>();
		add(grpWeekText);

		grpLocks = new FlxTypedGroup<FlxSprite>();
		add(grpLocks);

		// Stage Banner & Menu Characters
		add(bgSprite);

		grpWeekCharacters = new FlxTypedGroup<MenuCharacter>();
		add(grpWeekCharacters);

		// Right: Difficulty Card
		diffCardShadow = new FlxSprite(910, 480).makeGraphic(346, 178, FlxColor.WHITE);
		diffCardShadow.color = COL_PINK;
		diffCardShadow.angle = 1.2;
		diffCardShadow.antialiasing = aa;
		add(diffCardShadow);

		diffCardBg = new FlxSprite(904, 474).makeGraphic(346, 178, FlxColor.WHITE);
		diffCardBg.color = COL_DARK;
		diffCardBg.angle = 1.2;
		diffCardBg.antialiasing = aa;
		add(diffCardBg);

		var diffHeader = new FlxText(904, 482, 346, "DIFFICULTY", 22);
		diffHeader.setFormat(Paths.font("vcr.ttf"), 22, COL_CYAN, CENTER);
		diffHeader.angle = 1.2;
		diffHeader.antialiasing = aa;
		add(diffHeader);

		var ui_tex = Paths.getSparrowAtlas('campaign_menu_UI_assets');
		var num:Int = 0;

		for (i in 0...WeekData.weeksList.length)
		{
			var weekFile:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			if (!PlayableChar.isWeekAllowed(weekFile.folder, weekFile.fileName)) continue;
			var isLocked:Bool = weekIsLocked(WeekData.weeksList[i]);
			if (!isLocked || !weekFile.hiddenUntilUnlocked)
			{
				loadedWeeks.push(weekFile);
				WeekData.setDirectoryFromWeek(weekFile);

				var weekThing:MenuItem = new MenuItem(0, 505, WeekData.weeksList[i]);
				weekThing.y += ((weekThing.height + 20) * num);
				weekThing.targetY = num;
				weekThing.antialiasing = aa;
				grpWeekText.add(weekThing);

				weekThing.x = 390 + (488 - weekThing.width) * 0.5;

				if (isLocked)
				{
					var lock:FlxSprite = new FlxSprite(weekThing.width + 10 + weekThing.x);
					lock.antialiasing = aa;
					lock.frames = ui_tex;
					lock.animation.addByPrefix('lock', 'lock');
					lock.animation.play('lock');
					lock.ID = i;
					grpLocks.add(lock);
				}
				num++;
			}
		}

		if (loadedWeeks.length > 0) {
		WeekData.setDirectoryFromWeek(loadedWeeks[0]);
		var charArray:Array<String> = loadedWeeks[0].weekCharacters;
		for (char in 0...3)
		{
			var weekCharacterThing:MenuCharacter = new MenuCharacter((FlxG.width * 0.25) * (1 + char) - 150, charArray[char]);
			weekCharacterThing.y += 64;
			weekCharacterThing.antialiasing = aa;
			grpWeekCharacters.add(weekCharacterThing);
		}
		}

		difficultySelectors = new FlxGroup();
		add(difficultySelectors);

		leftArrow = new FlxSprite(924, 534);
		leftArrow.antialiasing = aa;
		leftArrow.frames = ui_tex;
		leftArrow.animation.addByPrefix('idle', "arrow left");
		leftArrow.animation.addByPrefix('press', "arrow push left");
		leftArrow.animation.play('idle');
		difficultySelectors.add(leftArrow);

		Difficulty.resetList();
		if (lastDifficultyName == '')
			lastDifficultyName = Difficulty.getDefault();
		curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(lastDifficultyName)));

		sprDifficulty = new FlxSprite(0, leftArrow.y);
		sprDifficulty.antialiasing = aa;
		difficultySelectors.add(sprDifficulty);

		rightArrow = new FlxSprite(1204, leftArrow.y);
		rightArrow.antialiasing = aa;
		rightArrow.frames = ui_tex;
		rightArrow.animation.addByPrefix('idle', 'arrow right');
		rightArrow.animation.addByPrefix('press', "arrow push right", 24, false);
		rightArrow.animation.play('idle');
		difficultySelectors.add(rightArrow);

		leftArrowHitArea = new FlxSprite(912, 520).makeGraphic(60, 80, 0x00000000);
		rightArrowHitArea = new FlxSprite(1184, 520).makeGraphic(60, 80, 0x00000000);

		// Bottom Controls Bar
		var barBg = new FlxSprite(0, FlxG.height - 32).makeGraphic(FlxG.width, 32, COL_DARK);
		barBg.alpha = 0.92;
		add(barBg);

		var barTxt = new FlxText(0, FlxG.height - 26, FlxG.width,
			"[UP/DOWN] WEEK   |   [LEFT/RIGHT] DIFFICULTY   |   [CTRL] GAMEPLAY CHANGERS   |   [R] RESET SCORE", 15);
		barTxt.setFormat(Paths.font("vcr.ttf"), 15, FlxColor.WHITE, CENTER);
		barTxt.antialiasing = aa;
		add(barTxt);

		if (loadedWeeks.length > 0) {
			changeWeek();
			changeDifficulty();
		} else {
			txtWeekTitle.text = "NO WEEKS FOR " + PlayableChar.currentData.name;
		}

		FlxG.mouse.visible = true;
		super.create();
	}

	override function closeSubState()
	{
		persistentUpdate = true;
		changeWeek();
		super.closeSubState();
	}

	override function update(elapsed:Float)
	{
		lerpScore = Math.floor(FlxMath.lerp(intendedScore, lerpScore, Math.exp(-elapsed * 30)));
		if (Math.abs(intendedScore - lerpScore) < 10) lerpScore = intendedScore;
		scoreText.text = "WEEK SCORE: " + lerpScore;

		FlxG.camera.zoom = FlxMath.lerp(1, FlxG.camera.zoom, Math.exp(-elapsed * 10));

		if (!movedBack && !selectedWeek && loadedWeeks.length > 0)
		{
			var upP = controls.UI_UP_P;
			var downP = controls.UI_DOWN_P;
			if (upP)
			{
				changeWeek(-1);
				FlxG.sound.play(Paths.sound('scrollMenu'));
			}
			if (downP)
			{
				changeWeek(1);
				FlxG.sound.play(Paths.sound('scrollMenu'));
			}

			if (FlxG.mouse.wheel != 0)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
				changeWeek(-FlxG.mouse.wheel);
			}

			if (controls.UI_RIGHT)
				rightArrow.animation.play('press');
			else
				rightArrow.animation.play('idle');

			if (controls.UI_LEFT)
				leftArrow.animation.play('press');
			else
				leftArrow.animation.play('idle');

			if (controls.UI_RIGHT_P)
				changeDifficulty(1);
			else if (controls.UI_LEFT_P)
				changeDifficulty(-1);
			else if (upP || downP)
				changeDifficulty();

			if (FlxG.mouse.justPressed)
			{
				if (FlxG.mouse.overlaps(leftArrowHitArea))
					changeDifficulty(-1);
				else if (FlxG.mouse.overlaps(rightArrowHitArea))
					changeDifficulty(1);
				else if (FlxG.mouse.overlaps(weekCardBg))
					selectWeek();
			}

			if (FlxG.keys.justPressed.CONTROL)
			{
				persistentUpdate = false;
				openSubState(new GameplayChangersSubstate());
			}
			else if (controls.RESET)
			{
				persistentUpdate = false;
				openSubState(new ResetScoreSubState('', curDifficulty, '', curWeek));
			}
			else if (controls.ACCEPT)
			{
				selectWeek();
			}
		}

		if (controls.BACK && !movedBack && !selectedWeek)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			movedBack = true;
			MusicBeatState.switchState(new MainMenuState());
		}

		super.update(elapsed);

		// Keep week items smoothly aligned inside the center card
		var bullShit:Int = 0;
		for (item in grpWeekText.members)
		{
			var targetY = bullShit - curWeek;
			item.targetY = targetY;
			item.alpha = (targetY == 0) ? 1.0 : 0.0;
			item.x = 390 + (488 - item.width) * 0.5;
			item.y = FlxMath.lerp(525 + (targetY * 90), item.y, Math.exp(-elapsed * 14));
			bullShit++;
		}

		grpLocks.forEach(function(lock:FlxSprite)
		{
			lock.y = grpWeekText.members[lock.ID].y;
			lock.visible = (lock.ID == curWeek);
		});
	}

	function selectWeek()
	{
		if (loadedWeeks.length == 0) return;
		if (!weekIsLocked(loadedWeeks[curWeek].fileName))
		{
			var songArray:Array<String> = [];
			var leWeek:Array<Dynamic> = loadedWeeks[curWeek].songs;
			for (i in 0...leWeek.length)
				songArray.push(leWeek[i][0]);

			try
			{
				PlayState.storyPlaylist = songArray;
				PlayState.isStoryMode = true;
				selectedWeek = true;

				var diffic = Difficulty.getFilePath(curDifficulty);
				if (diffic == null) diffic = '';

				PlayState.storyDifficulty = curDifficulty;
				PlayState.SONG = Song.loadFromJson(PlayState.storyPlaylist[0].toLowerCase() + diffic, PlayState.storyPlaylist[0].toLowerCase());
				PlayState.campaignScore = 0;
				PlayState.campaignMisses = 0;
			}
			catch (e:Dynamic)
			{
				trace('ERROR! $e');
				return;
			}

			if (stopspamming == false)
			{
				FlxG.sound.play(Paths.sound('confirmMenu'));
				grpWeekText.members[curWeek].isFlashing = true;

				for (char in grpWeekCharacters.members)
				{
					if (char.character != '' && char.hasConfirmAnimation)
						char.animation.play('confirm');
				}
				stopspamming = true;
			}

			new FlxTimer().start(1, function(tmr:FlxTimer)
			{
				LoadingState.loadAndSwitchState(new PlayState(), true);
				FreeplayState.destroyFreeplayVocals();
			});
		}
		else
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
		}
	}

	var tweenDifficulty:FlxTween;
	function changeDifficulty(change:Int = 0):Void
	{
		if (loadedWeeks.length == 0) return;
		curDifficulty += change;

		if (curDifficulty < 0)
			curDifficulty = Difficulty.list.length - 1;
		if (curDifficulty >= Difficulty.list.length)
			curDifficulty = 0;

		WeekData.setDirectoryFromWeek(loadedWeeks[curWeek]);

		var diff:String = Difficulty.getString(curDifficulty);
		var newImage:FlxGraphic = Paths.image('menudifficulties/' + Paths.formatToSongPath(diff));

		if (sprDifficulty.graphic != newImage)
		{
			sprDifficulty.loadGraphic(newImage);
			sprDifficulty.x = 904 + (346 - sprDifficulty.width) * 0.5;
			sprDifficulty.y = 540;
			sprDifficulty.alpha = 0;

			if (tweenDifficulty != null) tweenDifficulty.cancel();
			tweenDifficulty = FlxTween.tween(sprDifficulty, {y: 548, alpha: 1}, 0.08, {onComplete: function(twn:FlxTween)
			{
				tweenDifficulty = null;
			}});
		}
		lastDifficultyName = diff;

		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fileName, curDifficulty);
		#end
	}

	function changeWeek(change:Int = 0):Void
	{
		if (loadedWeeks.length == 0) return;
		curWeek += change;

		if (curWeek >= loadedWeeks.length)
			curWeek = 0;
		if (curWeek < 0)
			curWeek = loadedWeeks.length - 1;

		var leWeek:WeekData = loadedWeeks[curWeek];
		WeekData.setDirectoryFromWeek(leWeek);

		var leName:String = leWeek.storyName;
		txtWeekTitle.text = leName.toUpperCase();

		var unlocked:Bool = !weekIsLocked(leWeek.fileName);
		difficultySelectors.visible = unlocked;

		bgSprite.visible = true;
		var assetName:String = leWeek.weekBackground;
		if (assetName == null || assetName.length < 1)
			bgSprite.visible = false;
		else
		{
			bgSprite.loadGraphic(Paths.image('menubackgrounds/menu_' + assetName));
			bgSprite.setGraphicSize(FlxG.width - 68, 374);
			bgSprite.updateHitbox();
			bgSprite.setPosition(30, 76);
		}

		PlayState.storyWeek = curWeek;
		Difficulty.loadFromWeek();

		if (Difficulty.list.contains(Difficulty.getDefault()))
			curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(Difficulty.getDefault())));
		else
			curDifficulty = 0;

		var newPos:Int = Difficulty.list.indexOf(lastDifficultyName);
		if (newPos > -1) curDifficulty = newPos;

		updateText();
	}

	function weekIsLocked(name:String):Bool
	{
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked && leWeek.weekBefore.length > 0 && (!weekCompleted.exists(leWeek.weekBefore) || !weekCompleted.get(leWeek.weekBefore)));
	}

	function updateText()
	{
		var weekArray:Array<String> = loadedWeeks[curWeek].weekCharacters;
		for (i in 0...grpWeekCharacters.length)
			grpWeekCharacters.members[i].changeCharacter(weekArray[i]);

		var leWeek:WeekData = loadedWeeks[curWeek];
		var stringThing:Array<String> = [];
		for (i in 0...leWeek.songs.length)
			stringThing.push(leWeek.songs[i][0]);

		txtTracklist.text = '';
		for (i in 0...stringThing.length)
			txtTracklist.text += stringThing[i].toUpperCase() + '\n';

		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fileName, curDifficulty);
		#end
	}

	override function beatHit()
	{
		super.beatHit();
		FlxG.camera.zoom = 1.015;
		for (char in grpWeekCharacters.members)
		{
			if (char.character != '' && char.animation.getByName('idle') != null && (char.animation.curAnim == null || char.animation.curAnim.name != 'confirm'))
				char.animation.play('idle', true);
		}
	}
}
