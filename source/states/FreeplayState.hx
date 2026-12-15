package states;

import backend.WeekData;
import backend.Highscore;
import backend.Song;
import backend.PlayableChar;

import objects.HealthIcon;
import objects.MusicPlayer;

import options.GameplayChangersSubstate;
import substates.ResetScoreSubState;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.system.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import openfl.geom.Rectangle;

class FreeplayState extends MusicBeatState
{
	var songs:Array<SongMetadata> = [];

	private static var curSelected:Int = 0;
	var curDifficulty:Int = -1;
	private static var lastDifficultyName:String = Difficulty.getDefault();

	// View mode: true = Disc/Album Library Grid, false = Classic Icon+Name List
	private static var isLibraryMode:Bool = true;

	// Right-side score & difficulty panel (scoreBG kept for MusicPlayer compatibility)
	var scoreBG:FlxSprite;
	var scoreShadow:FlxSprite;
	var scoreCardItems:Array<flixel.FlxBasic> = [];
	var scoreText:FlxText;
	var ratingText:FlxText;
	var diffText:FlxText;
	var diffHintText:FlxText;
	var diffLeftArrow:FlxText;
	var diffRightArrow:FlxText;
	var pageText:FlxText;
	var backBtnShadow:FlxSprite;
	var backBtnBg:FlxSprite;

	var lerpScore:Int = 0;
	var lerpRating:Float = 0;
	var intendedScore:Int = 0;
	var intendedRating:Float = 0;

	// Top-left 3-bar toggle button
	var toggleShadow:FlxSprite;
	var toggleBg:FlxSprite;
	var toggleBars:Array<FlxSprite> = [];
	var modeLabel:FlxText;

	// 90s Black Vinyl Disc (peeks out when pressing SPACE)
	var vinylDisc:FlxSprite;
	var wasPlayingMusic:Bool = false;
	var showcaseSlotIndex:Int = -1;

	// Library Grid (6 visible slots: 3 cols x 2 rows)
	static inline var GRID_COLS:Int = 3;
	static inline var PAGE_SIZE:Int = 6;
	var curPage:Int = -1;

	var gridSlots:Array<{
		shadow:FlxSprite,
		card:FlxSprite,
		coverBg:FlxSprite,
		coverImg:FlxSprite,
		fallbackIcon:HealthIcon,
		title:FlxText,
		baseX:Float,
		baseY:Float
	}> = [];

	// Classic List (7 visible rows)
	static inline var LIST_VISIBLE:Int = 7;
	var listScrollOffset:Int = 0;
	var listRows:Array<{
		shadow:FlxSprite,
		bg:FlxSprite,
		icon:HealthIcon,
		title:FlxText,
		baseY:Float
	}> = [];

	// Audio & MusicPlayer
	var player:MusicPlayer;
	var instPlaying:Int = -1;
	public static var vocals:FlxSound = null;
	public static var opponentVocals:FlxSound = null;
	public var bottomText:FlxText;
	public var bottomString:String;
	var holdTime:Float = 0;

	var missingTextBG:FlxSprite;
	var missingText:FlxText;

	// Palette matching MainMenuState
	static inline var COL_BG_DARK:Int = 0xFF12081F;
	static inline var COL_CHECKER:Int = 0xFF1A0D2E;
	static inline var COL_PURPLE:Int = 0xFF5B2EFF;
	static inline var COL_CARD_DARK:Int = 0xFF241142;
	static inline var COL_PINK:Int = 0xFFFF2AA8;
	static inline var COL_CYAN:Int = 0xFF00F0FF;
	static inline var COL_YELLOW:Int = 0xFFFFE600;
	static inline var COL_SHADOW:Int = 0xFF090312;

	override function create()
	{
		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		FlxG.mouse.visible = true;
		var aa:Bool = ClientPrefs.data.antialiasing;

		if (WeekData.weeksList.length < 1)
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
			var leWeek:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			if (!PlayableChar.isWeekAllowed(leWeek.folder, leWeek.fileName)) continue;
			if (weekIsLocked(WeekData.weeksList[i])) continue;

			WeekData.setDirectoryFromWeek(leWeek);
			for (song in leWeek.songs)
			{
				var colors:Array<Int> = song[2];
				if (colors == null || colors.length < 3)
					colors = [146, 113, 253];
				addSong(song[0], i, song[1], FlxColor.fromRGB(colors[0], colors[1], colors[2]));
			}
		}
		Mods.loadTopMod();

		if (songs.length < 1)
		{
			FlxTransitionableState.skipNextTransIn = true;
			persistentUpdate = false;
			MusicBeatState.switchState(new states.ErrorState("NO SONGS FOR " + PlayableChar.currentData.name + "\n\nPress ACCEPT or BACK to return to Main Menu.",
				function() MusicBeatState.switchState(new states.MainMenuState()),
				function() MusicBeatState.switchState(new states.MainMenuState())));
			return;
		}

		// 1. Lightweight single-sprite checkerboard background
		var bg:FlxSprite = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, COL_BG_DARK);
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
		bg.scrollFactor.set(0, 0);
		add(bg);

		// 2. Top-left 3-bar (≡) Toggle Button + Header
		toggleShadow = new FlxSprite(34, 28).makeGraphic(56, 52, COL_PINK);
		toggleShadow.angle = -3;
		toggleShadow.antialiasing = aa;
		toggleShadow.scrollFactor.set(0, 0);
		add(toggleShadow);

		toggleBg = new FlxSprite(28, 22).makeGraphic(56, 52, COL_PURPLE);
		toggleBg.angle = -3;
		toggleBg.antialiasing = aa;
		toggleBg.scrollFactor.set(0, 0);
		add(toggleBg);

		for (b in 0...3)
		{
			var bar:FlxSprite = new FlxSprite(40, 34 + b * 11).makeGraphic(32, 5, FlxColor.WHITE);
			bar.angle = -3;
			bar.antialiasing = aa;
			bar.scrollFactor.set(0, 0);
			add(bar);
			toggleBars.push(bar);
		}

		var titleShadow:FlxSprite = new FlxSprite(106, 28).makeGraphic(270, 52, COL_PINK);
		titleShadow.angle = -3;
		titleShadow.antialiasing = aa;
		titleShadow.scrollFactor.set(0, 0);
		add(titleShadow);

		var titleBg:FlxSprite = new FlxSprite(100, 22).makeGraphic(270, 52, COL_PURPLE);
		titleBg.angle = -3;
		titleBg.antialiasing = aa;
		titleBg.scrollFactor.set(0, 0);
		add(titleBg);

		var titleTxt:FlxText = new FlxText(100, 30, 270, "FREEPLAY", 32);
		titleTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		titleTxt.borderSize = 3;
		titleTxt.angle = -3;
		titleTxt.antialiasing = aa;
		titleTxt.scrollFactor.set(0, 0);
		add(titleTxt);

		modeLabel = new FlxText(392, 26, 360, "", 18);
		modeLabel.setFormat(Paths.font("vcr.ttf"), 18, COL_CYAN, LEFT, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		modeLabel.borderSize = 2;
		modeLabel.scrollFactor.set(0, 0);
		add(modeLabel);

		pageText = new FlxText(392, 52, 200, "", 16);
		pageText.setFormat(Paths.font("vcr.ttf"), 16, COL_YELLOW, LEFT, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		pageText.borderSize = 2;
		pageText.scrollFactor.set(0, 0);
		add(pageText);

		// 3. 90s Black Vinyl Disc (bigger + clear spin marks so rotation is unmistakable)
		vinylDisc = new FlxSprite(0, 0).makeGraphic(236, 236, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(vinylDisc, 118, 118, 116, 0xFF101016);
		FlxSpriteUtil.drawCircle(vinylDisc, 118, 118, 96, 0xFF1F1F2B);
		FlxSpriteUtil.drawCircle(vinylDisc, 118, 118, 92, 0xFF101016);
		FlxSpriteUtil.drawCircle(vinylDisc, 118, 118, 70, 0xFF1F1F2B);
		FlxSpriteUtil.drawCircle(vinylDisc, 118, 118, 66, 0xFF101016);
		// Spin shine lines & label dot so rotation is clearly visible
		FlxSpriteUtil.drawLine(vinylDisc, 118, 12, 118, 76, {thickness: 5, color: 0x55FFFFFF});
		FlxSpriteUtil.drawLine(vinylDisc, 118, 160, 118, 224, {thickness: 5, color: 0x55FFFFFF});
		FlxSpriteUtil.drawCircle(vinylDisc, 118, 118, 40, COL_PINK);
		FlxSpriteUtil.drawCircle(vinylDisc, 118, 94, 6, COL_YELLOW);
		FlxSpriteUtil.drawCircle(vinylDisc, 118, 118, 12, COL_BG_DARK);
		vinylDisc.antialiasing = aa;
		vinylDisc.scrollFactor.set(0, 0);
		vinylDisc.visible = false;
		add(vinylDisc);

		// 4. Build 6 Library Grid Slots (3x2)
		var startX:Float = 34;
		var startY:Float = 102;
		var cardW:Int = 258;
		var cardH:Int = 254;
		var gapX:Float = 24;
		var gapY:Float = 22;

		for (i in 0...PAGE_SIZE)
		{
			var col:Int = i % GRID_COLS;
			var row:Int = Std.int(i / GRID_COLS);
			var cx:Float = startX + col * (cardW + gapX);
			var cy:Float = startY + row * (cardH + gapY);

			var shadow:FlxSprite = new FlxSprite(cx + 8, cy + 8).makeGraphic(cardW, cardH, FlxColor.WHITE);
			shadow.color = COL_PINK;
			shadow.angle = -1.5;
			shadow.antialiasing = aa;
			shadow.scrollFactor.set(0, 0);
			add(shadow);

			var card:FlxSprite = new FlxSprite(cx, cy).makeGraphic(cardW, cardH, FlxColor.WHITE);
			card.color = COL_CARD_DARK;
			card.angle = -1.5;
			card.antialiasing = aa;
			card.scrollFactor.set(0, 0);
			add(card);

			var coverBg:FlxSprite = new FlxSprite(cx + 54, cy + 16).makeGraphic(150, 150, FlxColor.WHITE);
			coverBg.color = COL_PURPLE;
			coverBg.antialiasing = aa;
			coverBg.scrollFactor.set(0, 0);
			add(coverBg);

			var coverImg:FlxSprite = new FlxSprite(cx + 54, cy + 16);
			coverImg.antialiasing = aa;
			coverImg.scrollFactor.set(0, 0);
			coverImg.visible = false;
			add(coverImg);

			var fallbackIcon:HealthIcon = new HealthIcon('bf', false);
			fallbackIcon.setPosition(cx + 54, cy + 16);
			fallbackIcon.scrollFactor.set(0, 0);
			add(fallbackIcon);

			var title:FlxText = new FlxText(cx + 10, cy + 182, cardW - 20, "", 22);
			title.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
			title.borderSize = 2;
			title.antialiasing = aa;
			title.scrollFactor.set(0, 0);
			add(title);

			gridSlots.push({
				shadow: shadow,
				card: card,
				coverBg: coverBg,
				coverImg: coverImg,
				fallbackIcon: fallbackIcon,
				title: title,
				baseX: cx,
				baseY: cy
			});
		}

		// 5. Build Classic List Rows (Icon + Song Name only)
		for (i in 0...LIST_VISIBLE)
		{
			var ry:Float = 104 + i * 78;

			var shadow:FlxSprite = new FlxSprite(44, ry + 6).makeGraphic(800, 64, FlxColor.WHITE);
			shadow.color = COL_PINK;
			shadow.angle = -1;
			shadow.antialiasing = aa;
			shadow.scrollFactor.set(0, 0);
			add(shadow);

			var bgRow:FlxSprite = new FlxSprite(38, ry).makeGraphic(800, 64, FlxColor.WHITE);
			bgRow.color = COL_CARD_DARK;
			bgRow.angle = -1;
			bgRow.antialiasing = aa;
			bgRow.scrollFactor.set(0, 0);
			add(bgRow);

			var icon:HealthIcon = new HealthIcon('bf', false);
			icon.setGraphicSize(50, 50);
			icon.updateHitbox();
			icon.offset.set(0, 0);
			icon.setPosition(52, ry + 7);
			icon.scrollFactor.set(0, 0);
			add(icon);

			var title:FlxText = new FlxText(138, ry + 15, 680, "", 28);
			title.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
			title.borderSize = 2;
			title.antialiasing = aa;
			title.scrollFactor.set(0, 0);
			add(title);

			listRows.push({
				shadow: shadow,
				bg: bgRow,
				icon: icon,
				title: title,
				baseY: ry
			});
		}

		// 6. Right-Side Score & Difficulty Card (scoreBG preserved for MusicPlayer)
		scoreShadow = new FlxSprite(924, 114).makeGraphic(330, 344, COL_CYAN);
		scoreShadow.angle = -2.5;
		scoreShadow.antialiasing = aa;
		scoreShadow.scrollFactor.set(0, 0);
		add(scoreShadow);

		scoreBG = new FlxSprite(916, 106).makeGraphic(330, 344, COL_PURPLE);
		scoreBG.angle = -2.5;
		scoreBG.antialiasing = aa;
		scoreBG.scrollFactor.set(0, 0);
		add(scoreBG);

		var bestLabel:FlxText = new FlxText(930, 126, 302, "PERSONAL BEST", 18);
		bestLabel.setFormat(Paths.font("vcr.ttf"), 18, COL_YELLOW, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		bestLabel.borderSize = 2;
		bestLabel.scrollFactor.set(0, 0);
		add(bestLabel);

		scoreText = new FlxText(930, 154, 302, "0", 40);
		scoreText.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		scoreText.borderSize = 3;
		scoreText.scrollFactor.set(0, 0);
		add(scoreText);

		ratingText = new FlxText(930, 206, 302, "ACCURACY: 0%", 20);
		ratingText.setFormat(Paths.font("vcr.ttf"), 20, COL_CYAN, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		ratingText.borderSize = 2;
		ratingText.scrollFactor.set(0, 0);
		add(ratingText);

		var diffBox:FlxSprite = new FlxSprite(936, 270).makeGraphic(290, 58, COL_BG_DARK);
		diffBox.angle = -2;
		diffBox.antialiasing = aa;
		diffBox.scrollFactor.set(0, 0);
		add(diffBox);

		diffLeftArrow = new FlxText(942, 282, 36, "<", 28);
		diffLeftArrow.setFormat(Paths.font("vcr.ttf"), 28, COL_PINK, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		diffLeftArrow.borderSize = 2;
		diffLeftArrow.scrollFactor.set(0, 0);
		add(diffLeftArrow);

		diffText = new FlxText(976, 284, 210, "NORMAL", 24);
		diffText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		diffText.borderSize = 2;
		diffText.scrollFactor.set(0, 0);
		add(diffText);

		diffRightArrow = new FlxText(1184, 282, 36, ">", 28);
		diffRightArrow.setFormat(Paths.font("vcr.ttf"), 28, COL_PINK, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		diffRightArrow.borderSize = 2;
		diffRightArrow.scrollFactor.set(0, 0);
		add(diffRightArrow);

		diffHintText = new FlxText(930, 362, 302, "[Q / E] DIFFICULTY", 14);
		diffHintText.setFormat(Paths.font("vcr.ttf"), 15, 0xFFE2D4FF, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		diffHintText.borderSize = 2;
		diffHintText.scrollFactor.set(0, 0);
		add(diffHintText);
		bottomText = diffHintText;
		bottomString = "[Q / E] DIFFICULTY";
		scoreCardItems = [scoreShadow, scoreBG, bestLabel, scoreText, ratingText, diffBox, diffLeftArrow, diffText, diffRightArrow, diffHintText];

		// Bottom-Right < BACK Button (no overlap with MusicPlayer)
		backBtnShadow = new FlxSprite(FlxG.width - 164, 626).makeGraphic(140, 46, COL_PINK);
		backBtnShadow.angle = -2;
		backBtnShadow.antialiasing = aa;
		backBtnShadow.scrollFactor.set(0, 0);
		add(backBtnShadow);

		backBtnBg = new FlxSprite(FlxG.width - 170, 620).makeGraphic(140, 46, COL_PURPLE);
		backBtnBg.angle = -2;
		backBtnBg.antialiasing = aa;
		backBtnBg.scrollFactor.set(0, 0);
		add(backBtnBg);

		var backBtnTxt:FlxText = new FlxText(FlxG.width - 170, 629, 140, "< BACK", 22);
		backBtnTxt.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		backBtnTxt.borderSize = 2;
		backBtnTxt.angle = -2;
		backBtnTxt.antialiasing = aa;
		backBtnTxt.scrollFactor.set(0, 0);
		add(backBtnTxt);

		// 7. Bottom Controls Bar
		var bottomBg:FlxSprite = new FlxSprite(0, FlxG.height - 34).makeGraphic(FlxG.width, 34, COL_SHADOW);
		bottomBg.scrollFactor.set(0, 0);
		add(bottomBg);

		var bottomTxt:FlxText = new FlxText(0, FlxG.height - 27, FlxG.width,
			"[TAB] SWITCH VIEW   |   [SPACE] LISTEN   |   [CTRL] GAMEPLAY CHANGERS   |   [RESET] CLEAR SCORE", 16);
		bottomTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER);
		bottomTxt.scrollFactor.set(0, 0);
		add(bottomTxt);

		// Missing chart warning popup
		missingTextBG = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		missingTextBG.alpha = 0.65;
		missingTextBG.visible = false;
		missingTextBG.scrollFactor.set(0, 0);
		add(missingTextBG);

		missingText = new FlxText(50, 0, FlxG.width - 100, '', 24);
		missingText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		missingText.scrollFactor.set(0, 0);
		missingText.visible = false;
		add(missingText);

		if (curSelected >= songs.length) curSelected = 0;
		curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(lastDifficultyName)));

		player = new MusicPlayer(this);
		add(player);

		applyViewMode();
		changeSelection();
		positionHighscore();

		super.create();
	}

	function positionHighscore()
	{
		if (scoreBG != null)
			scoreBG.x = 916;
	}

	function applyViewMode()
	{
		for (slot in gridSlots)
		{
			slot.shadow.visible = isLibraryMode;
			slot.card.visible = isLibraryMode;
			slot.coverBg.visible = isLibraryMode;
			slot.coverImg.visible = false;
			slot.fallbackIcon.visible = isLibraryMode;
			slot.title.visible = isLibraryMode;
		}

		for (row in listRows)
		{
			row.shadow.visible = !isLibraryMode;
			row.bg.visible = !isLibraryMode;
			row.icon.visible = !isLibraryMode;
			row.title.visible = !isLibraryMode;
		}

		modeLabel.text = isLibraryMode ? "LIBRARY VIEW (DISC)" : "CLASSIC LIST VIEW";
		diffHintText.text = isLibraryMode ? "[Q / E] DIFFICULTY" : "[LEFT / RIGHT] DIFFICULTY";

		curPage = -1;
		refreshVisibleSongs();
	}

	function refreshVisibleSongs()
	{
		if (songs.length == 0) return;

		if (isLibraryMode)
		{
			var newPage:Int = Std.int(curSelected / PAGE_SIZE);
			var totalPages:Int = Std.int(Math.max(1, Math.ceil(songs.length / PAGE_SIZE)));
			pageText.text = "PAGE " + (newPage + 1) + "/" + totalPages;

			if (newPage != curPage)
			{
				curPage = newPage;
				var startIdx:Int = curPage * PAGE_SIZE;

				for (i in 0...PAGE_SIZE)
				{
					var slot = gridSlots[i];
					var songIdx:Int = startIdx + i;

					if (songIdx < songs.length)
					{
						var song = songs[songIdx];
						slot.shadow.visible = true;
						slot.card.visible = true;
						slot.coverBg.visible = true;
						slot.coverBg.color = song.color;
						slot.title.visible = true;
						slot.title.text = song.songName;

						Mods.currentModDirectory = song.folder;
						var slug:String = Paths.formatToSongPath(song.songName);

						if (Paths.fileExists('images/disc/' + slug + '.png', IMAGE))
						{
							slot.coverImg.loadGraphic(Paths.image('disc/' + slug));
							slot.coverImg.setGraphicSize(150, 150);
							slot.coverImg.updateHitbox();
							slot.coverImg.setPosition(slot.baseX + 54, slot.baseY + 16);
							slot.coverImg.antialiasing = ClientPrefs.data.antialiasing;
							slot.coverImg.visible = true;
							slot.fallbackIcon.visible = false;
						}
						else if (Paths.fileExists('images/unknownMod.png', IMAGE))
						{
							slot.coverImg.loadGraphic(Paths.image('unknownMod'));
							slot.coverImg.setGraphicSize(150, 150);
							slot.coverImg.updateHitbox();
							slot.coverImg.setPosition(slot.baseX + 54, slot.baseY + 16);
							slot.coverImg.antialiasing = ClientPrefs.data.antialiasing;
							slot.coverImg.visible = true;
							slot.fallbackIcon.visible = false;
						}
						else
						{
							slot.coverImg.visible = false;
							slot.fallbackIcon.changeIcon(song.songCharacter);
							slot.fallbackIcon.setGraphicSize(130, 130);
							slot.fallbackIcon.updateHitbox();
							slot.fallbackIcon.setPosition(slot.baseX + 64, slot.baseY + 26);
							slot.fallbackIcon.visible = true;
						}
					}
					else
					{
						slot.shadow.visible = false;
						slot.card.visible = false;
						slot.coverBg.visible = false;
						slot.coverImg.visible = false;
						slot.fallbackIcon.visible = false;
						slot.title.visible = false;
					}
				}
			}

			var localIdx:Int = curSelected % PAGE_SIZE;
			for (i in 0...PAGE_SIZE)
			{
				var slot = gridSlots[i];
				if (!slot.card.visible) continue;
				var isSel:Bool = (i == localIdx);
				slot.card.color = isSel ? COL_PINK : COL_CARD_DARK;
				slot.shadow.color = isSel ? COL_YELLOW : COL_PINK;
				slot.title.color = isSel ? FlxColor.WHITE : 0xFFE2D4FF;

				var targetY:Float = isSel ? slot.baseY - 6 : slot.baseY;
				slot.card.y = targetY;
				slot.shadow.y = targetY + 8;
				slot.coverBg.y = targetY + 16;
				slot.coverImg.y = targetY + 16;
				slot.fallbackIcon.y = targetY + 26;
				slot.title.y = targetY + 182;
			}
		}
		else
		{
			pageText.text = (curSelected + 1) + "/" + songs.length;

			if (curSelected < listScrollOffset)
				listScrollOffset = curSelected;
			else if (curSelected >= listScrollOffset + LIST_VISIBLE)
				listScrollOffset = curSelected - LIST_VISIBLE + 1;

			for (i in 0...LIST_VISIBLE)
			{
				var row = listRows[i];
				var songIdx:Int = listScrollOffset + i;
				if (songIdx < songs.length)
				{
					var song = songs[songIdx];
					var isSel:Bool = (songIdx == curSelected);

					row.shadow.visible = true;
					row.bg.visible = true;
					row.icon.visible = true;
					row.title.visible = true;

					Mods.currentModDirectory = song.folder;
					row.icon.changeIcon(song.songCharacter);
					row.icon.setGraphicSize(isSel ? 54 : 48, isSel ? 54 : 48);
					row.icon.updateHitbox();
					row.icon.offset.set(0, 0);
					row.icon.setPosition(isSel ? 58 : 52, row.baseY + (isSel ? 5 : 8));

					row.title.text = song.songName;
					row.title.x = isSel ? 148 : 138;
					row.title.color = isSel ? FlxColor.WHITE : 0xFFE2D4FF;

					row.bg.color = isSel ? COL_PINK : COL_CARD_DARK;
					row.shadow.color = isSel ? COL_YELLOW : COL_PINK;
					row.bg.x = isSel ? 46 : 38;
					row.shadow.x = isSel ? 54 : 44;
				}
				else
				{
					row.shadow.visible = false;
					row.bg.visible = false;
					row.icon.visible = false;
					row.title.visible = false;
				}
			}
		}
	}

	function setScoreCardVisible(vis:Bool)
	{
		for (item in scoreCardItems)
			if (item != null) item.visible = vis;
	}

	function startVinylShowcase()
	{
		if (!isLibraryMode) return;

		setScoreCardVisible(false);
		showcaseSlotIndex = curSelected % PAGE_SIZE;
		var activeSlot = gridSlots[showcaseSlotIndex];
		var leftX:Float = 68;
		var rowY:Float = activeSlot.baseY - 6;
		var sideIdx:Int = (showcaseSlotIndex + 1) % PAGE_SIZE;

		for (i in 0...PAGE_SIZE)
		{
			var slot = gridSlots[i];
			if (!slot.card.visible) continue;

			if (i == showcaseSlotIndex)
			{
				FlxTween.tween(slot.card, {x: leftX}, 0.3, {ease: FlxEase.backOut});
				FlxTween.tween(slot.shadow, {x: leftX + 8}, 0.3, {ease: FlxEase.backOut});
				FlxTween.tween(slot.coverBg, {x: leftX + 54}, 0.3, {ease: FlxEase.backOut});
				FlxTween.tween(slot.coverImg, {x: leftX + 54}, 0.3, {ease: FlxEase.backOut});
				FlxTween.tween(slot.fallbackIcon, {x: leftX + 64}, 0.3, {ease: FlxEase.backOut});
				FlxTween.tween(slot.title, {x: leftX + 10}, 0.3, {ease: FlxEase.backOut});
			}
			else if (i == sideIdx)
			{
				var sideX:Float = 950;
				FlxTween.tween(slot.card, {x: sideX, alpha: 0.55}, 0.3, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.shadow, {x: sideX + 8, alpha: 0.55}, 0.3, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.coverBg, {x: sideX + 54, alpha: 0.55}, 0.3, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.coverImg, {x: sideX + 54, alpha: 0.55}, 0.3, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.fallbackIcon, {x: sideX + 64, alpha: 0.55}, 0.3, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.title, {x: sideX + 10, alpha: 0.55}, 0.3, {ease: FlxEase.quadOut});
			}
			else
			{
				FlxTween.tween(slot.card, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.shadow, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.coverBg, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.coverImg, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.fallbackIcon, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
				FlxTween.tween(slot.title, {alpha: 0}, 0.25, {ease: FlxEase.quadOut});
			}
		}

		vinylDisc.visible = true;
		vinylDisc.alpha = 1;
		vinylDisc.setPosition(leftX + 70, rowY + 8);
		FlxTween.cancelTweensOf(vinylDisc);
		FlxTween.tween(vinylDisc, {x: leftX + 148}, 0.38, {ease: FlxEase.backOut});
	}

	function stopPreviewMusic()
	{
		destroyFreeplayVocals();
		if (player != null)
		{
			player.playingMusic = false;
			player.switchPlayMusic();
		}
		instPlaying = -1;
		FlxG.sound.playMusic(Paths.music('freakyMenu'), 0.7);
		stopVinylShowcase();
	}

	function stopVinylShowcase()
	{
		setScoreCardVisible(true);
		if (vinylDisc != null)
		{
			FlxTween.cancelTweensOf(vinylDisc);
			vinylDisc.visible = false;
		}

		for (i in 0...PAGE_SIZE)
		{
			var slot = gridSlots[i];
			if (!slot.card.visible) continue;

			FlxTween.cancelTweensOf(slot.card);
			FlxTween.cancelTweensOf(slot.shadow);
			FlxTween.cancelTweensOf(slot.coverBg);
			FlxTween.cancelTweensOf(slot.coverImg);
			FlxTween.cancelTweensOf(slot.fallbackIcon);
			FlxTween.cancelTweensOf(slot.title);

			FlxTween.tween(slot.card, {x: slot.baseX, alpha: 1}, 0.25, {ease: FlxEase.quadOut});
			FlxTween.tween(slot.shadow, {x: slot.baseX + 8, alpha: 1}, 0.25, {ease: FlxEase.quadOut});
			FlxTween.tween(slot.coverBg, {x: slot.baseX + 54, alpha: 1}, 0.25, {ease: FlxEase.quadOut});
			FlxTween.tween(slot.coverImg, {x: slot.baseX + 54, alpha: 1}, 0.25, {ease: FlxEase.quadOut});
			FlxTween.tween(slot.fallbackIcon, {x: slot.baseX + 64, alpha: 1}, 0.25, {ease: FlxEase.quadOut});
			FlxTween.tween(slot.title, {x: slot.baseX + 10, alpha: 1}, 0.25, {ease: FlxEase.quadOut});
		}
		showcaseSlotIndex = -1;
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

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.7)
			FlxG.sound.music.volume += 0.5 * elapsed;

		FlxG.camera.zoom = FlxMath.lerp(1, FlxG.camera.zoom, FlxMath.bound(1 - (elapsed * 6), 0, 1));

		lerpScore = Math.floor(FlxMath.lerp(intendedScore, lerpScore, Math.exp(-elapsed * 24)));
		lerpRating = FlxMath.lerp(intendedRating, lerpRating, Math.exp(-elapsed * 12));

		if (Math.abs(lerpScore - intendedScore) <= 10)
			lerpScore = intendedScore;
		if (Math.abs(lerpRating - intendedRating) <= 0.01)
			lerpRating = intendedRating;

		var ratingSplit:Array<String> = Std.string(CoolUtil.floorDecimal(lerpRating * 100, 2)).split('.');
		if (ratingSplit.length < 2) ratingSplit.push('');
		while (ratingSplit[1].length < 2) ratingSplit[1] += '0';

		scoreText.text = Std.string(lerpScore);
		ratingText.text = "ACCURACY: " + ratingSplit.join('.') + "%";

		if (FlxG.mouse.justPressed && FlxG.mouse.overlaps(backBtnBg))
		{
			stopPreviewMusic();
			persistentUpdate = false;
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(new MainMenuState());
			return;
		}

		if (player != null && player.playingMusic)
		{
			wasPlayingMusic = true;
			if (vinylDisc != null && vinylDisc.visible)
				vinylDisc.angle += 110 * elapsed;

			if (controls.BACK || FlxG.keys.justPressed.ESCAPE || FlxG.mouse.justPressedRight)
			{
				stopPreviewMusic();
				return;
			}

			super.update(elapsed);
			return;
		}
		else if (wasPlayingMusic)
		{
			wasPlayingMusic = false;
			stopVinylShowcase();
		}

		if (FlxG.keys.justPressed.TAB || (FlxG.mouse.overlaps(toggleBg) && FlxG.mouse.justPressed))
		{
			FlxG.sound.play(Paths.sound('scrollMenu'));
			isLibraryMode = !isLibraryMode;
			applyViewMode();
		}

		var shiftMult:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;
		if (songs.length > 1)
		{
			if (FlxG.keys.justPressed.HOME)
			{
				curSelected = 0;
				changeSelection();
				holdTime = 0;
			}
			else if (FlxG.keys.justPressed.END)
			{
				curSelected = songs.length - 1;
				changeSelection();
				holdTime = 0;
			}

			if (isLibraryMode)
			{
				if (controls.UI_LEFT_P) changeSelection(-1);
				if (controls.UI_RIGHT_P) changeSelection(1);
				if (controls.UI_UP_P) changeSelection(-GRID_COLS);
				if (controls.UI_DOWN_P) changeSelection(GRID_COLS);
			}
			else
			{
				if (controls.UI_UP_P) { changeSelection(-shiftMult); holdTime = 0; }
				if (controls.UI_DOWN_P) { changeSelection(shiftMult); holdTime = 0; }
				if (controls.UI_DOWN || controls.UI_UP)
				{
					var checkLastHold:Int = Math.floor((holdTime - 0.5) * 10);
					holdTime += elapsed;
					var checkNewHold:Int = Math.floor((holdTime - 0.5) * 10);
					if (holdTime > 0.5 && checkNewHold - checkLastHold > 0)
						changeSelection((checkNewHold - checkLastHold) * (controls.UI_UP ? -shiftMult : shiftMult));
				}
			}

			if (FlxG.mouse.wheel != 0)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.3);
				changeSelection(-FlxG.mouse.wheel);
			}
		}

		if (isLibraryMode)
		{
			if (FlxG.keys.justPressed.Q) changeDiff(-1);
			if (FlxG.keys.justPressed.E) changeDiff(1);
		}
		else
		{
			if (controls.UI_LEFT_P) changeDiff(-1);
			if (controls.UI_RIGHT_P) changeDiff(1);
		}

		if (FlxG.mouse.justPressed)
		{
			if (FlxG.mouse.overlaps(diffLeftArrow))
				changeDiff(-1);
			else if (FlxG.mouse.overlaps(diffRightArrow))
				changeDiff(1);
		}

		if (isLibraryMode)
		{
			var startIdx:Int = curPage * PAGE_SIZE;
			for (i in 0...PAGE_SIZE)
			{
				var slot = gridSlots[i];
				if (!slot.card.visible) continue;
				if (FlxG.mouse.overlaps(slot.card))
				{
					var targetIdx:Int = startIdx + i;
					if ((FlxG.mouse.deltaX != 0 || FlxG.mouse.deltaY != 0) && curSelected != targetIdx)
					{
						curSelected = targetIdx;
						changeSelection(0);
					}
					if (FlxG.mouse.justPressed)
					{
						enterSelectedSong();
						break;
					}
				}
			}
		}
		else
		{
			for (i in 0...LIST_VISIBLE)
			{
				var row = listRows[i];
				if (!row.bg.visible) continue;
				if (FlxG.mouse.overlaps(row.bg))
				{
					var targetIdx:Int = listScrollOffset + i;
					if ((FlxG.mouse.deltaX != 0 || FlxG.mouse.deltaY != 0) && curSelected != targetIdx)
					{
						curSelected = targetIdx;
						changeSelection(0);
					}
					if (FlxG.mouse.justPressed)
					{
						enterSelectedSong();
						break;
					}
				}
			}
		}

		if (controls.BACK || FlxG.mouse.justPressedRight)
		{
			persistentUpdate = false;
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(new MainMenuState());
		}

		if (FlxG.keys.justPressed.CONTROL)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}
		else if (FlxG.keys.justPressed.SPACE)
		{
			if (instPlaying != curSelected)
			{
				destroyFreeplayVocals();
				FlxG.sound.music.volume = 0;
				Mods.currentModDirectory = songs[curSelected].folder;
				var songLower:String = Paths.formatToSongPath(songs[curSelected].songName);
				var poop:String = Highscore.formatSong(songLower, curDifficulty);
				PlayState.SONG = Song.loadFromJson(poop, songLower);
				FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 0.7);
				if (PlayState.SONG.needsVoices)
				{
					var pVoc = Paths.voices(PlayState.SONG.song, "Player");
					if (pVoc == null) pVoc = Paths.voices(PlayState.SONG.song);
					if (pVoc != null) {
						vocals = new FlxSound().loadEmbedded(pVoc);
						FlxG.sound.list.add(vocals);
						vocals.persist = true;
						vocals.looped = true;
						vocals.volume = 0.7;
						vocals.play();
						vocals.time = FlxG.sound.music.time;
					}
					var oVoc = Paths.voices(PlayState.SONG.song, "Opponent");
					if (oVoc != null) {
						opponentVocals = new FlxSound().loadEmbedded(oVoc);
						FlxG.sound.list.add(opponentVocals);
						opponentVocals.persist = true;
						opponentVocals.looped = true;
						opponentVocals.volume = 0.7;
						opponentVocals.play();
						opponentVocals.time = FlxG.sound.music.time;
					}
				}
				else {
					vocals = null;
					opponentVocals = null;
				}
				instPlaying = curSelected;
				player.playingMusic = true;
				player.curTime = 0;
				player.switchPlayMusic();
				startVinylShowcase();
			}
		}
		else if (controls.ACCEPT)
		{
			enterSelectedSong();
		}
		else if (controls.RESET)
		{
			persistentUpdate = false;
			openSubState(new ResetScoreSubState(songs[curSelected].songName, curDifficulty, songs[curSelected].songCharacter));
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		super.update(elapsed);
	}

	function enterSelectedSong()
	{
		persistentUpdate = false;
		var songLowercase:String = Paths.formatToSongPath(songs[curSelected].songName);
		var poop:String = Highscore.formatSong(songLowercase, curDifficulty);

		try
		{
			PlayState.SONG = Song.loadFromJson(poop, songLowercase);
			PlayState.isStoryMode = false;
			PlayState.storyDifficulty = curDifficulty;
		}
		catch (e:Dynamic)
		{
			var errorStr:String = e.toString();
			if (errorStr.startsWith('[file_contents,assets/data/'))
				errorStr = 'Missing file: ' + errorStr.substring(27, errorStr.length - 1);
			missingText.text = 'ERROR WHILE LOADING CHART:\n' + errorStr;
			missingText.screenCenter(Y);
			missingText.visible = true;
			missingTextBG.visible = true;
			FlxG.sound.play(Paths.sound('cancelMenu'));
			return;
		}

		LoadingState.loadAndSwitchState(new PlayState());
		FlxG.sound.music.volume = 0;
		destroyFreeplayVocals();
	}

	public static function destroyFreeplayVocals()
	{
		if (vocals != null)
		{
			vocals.stop();
			vocals.destroy();
		}
		vocals = null;

		if (opponentVocals != null)
		{
			opponentVocals.stop();
			opponentVocals.destroy();
		}
		opponentVocals = null;
	}

	function changeDiff(change:Int = 0)
	{
		curDifficulty += change;
		if (curDifficulty < 0)
			curDifficulty = Difficulty.list.length - 1;
		if (curDifficulty >= Difficulty.list.length)
			curDifficulty = 0;

		#if !switch
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		#end

		lastDifficultyName = Difficulty.getString(curDifficulty);
		diffText.text = lastDifficultyName.toUpperCase();

		positionHighscore();
		missingText.visible = false;
		missingTextBG.visible = false;
	}

	function changeSelection(change:Int = 0, playSound:Bool = true)
	{
		if (songs.length == 0) return;

		if (playSound)
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		curSelected += change;
		if (curSelected < 0)
			curSelected = songs.length - 1;
		if (curSelected >= songs.length)
			curSelected = 0;

		Mods.currentModDirectory = songs[curSelected].folder;
		PlayState.storyWeek = songs[curSelected].week;
		Difficulty.loadFromWeek();

		var savedDiff:String = songs[curSelected].lastDifficulty;
		var lastDiff:Int = Difficulty.list.indexOf(lastDifficultyName);
		if (savedDiff != null && !Difficulty.list.contains(savedDiff) && Difficulty.list.contains(savedDiff))
			curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(savedDiff)));
		else if (lastDiff > -1)
			curDifficulty = lastDiff;
		else if (Difficulty.list.contains(Difficulty.getDefault()))
			curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(Difficulty.getDefault())));
		else
			curDifficulty = 0;

		changeDiff(0);
		refreshVisibleSongs();
	}

	override function beatHit()
	{
		super.beatHit();
		FlxG.camera.zoom = 1.012;
	}

	override function destroy()
	{
		super.destroy();
		FlxG.autoPause = ClientPrefs.data.autoPause;
		if (!FlxG.sound.music.playing)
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
		if (this.folder == null) this.folder = '';
	}
}
