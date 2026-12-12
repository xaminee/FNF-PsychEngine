package states;

import flixel.FlxObject;
import flixel.effects.FlxFlicker;
import lime.app.Application;
import states.editors.MasterEditorMenu;
import options.OptionsState;

class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '1.0.4'; // This is also used for Discord RPC
	public static var curSelected:Int = 0;

	var optionIds:Array<String> = [];
	var optionLabels:Array<String> = [];
	var optionDescs:Array<String> = [];
	var optionColors:Array<FlxColor> = [];

	var barBgs:Array<FlxSprite> = [];
	var barAccents:Array<FlxSprite> = [];
	var barTopLines:Array<FlxSprite> = [];
	var barTexts:Array<FlxText> = [];
	var barNums:Array<FlxText> = [];
	var barBaseX:Float = 108;

	var bg:FlxSprite;
	var magenta:FlxSprite;
	var camFollow:FlxObject;

	// Right-side info & visualizer panel
	var panelAccent:FlxSprite;
	var panelTitle:FlxText;
	var panelDesc:FlxText;
	var eqBars:Array<FlxSprite> = [];

	// Far-left Pen / Editors button
	var penBtnBg:FlxSprite;
	var penBtnBorder:FlxSprite;
	var penIconParts:Array<FlxSprite> = [];
	var penLabel:FlxText;
	var penTooltip:FlxText;
	var hoveringPen:Bool = false;

	var animTimer:Float = 0;
	var selectedSomethin:Bool = false;
	var timeNotMoving:Float = 0;

	static var showOutdatedWarning:Bool = true;

	override function create()
	{
		super.create();

		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		persistentUpdate = persistentDraw = true;
		FlxG.mouse.visible = true;

		// Build options list dynamically
		addMenuOption('story_mode', 'STORY MODE', 'Play through the main story weeks.', 0xFF00E5FF);
		addMenuOption('freeplay', 'FREEPLAY', 'Jump into any song and chase high scores.', 0xFF00FF9D);
		#if MODS_ALLOWED
		addMenuOption('mods', 'MODS', 'Enable, disable and manage your installed mods.', 0xFFB366FF);
		#end
		#if ACHIEVEMENTS_ALLOWED
		addMenuOption('achievements', 'ACHIEVEMENTS', 'Check your unlocked trophies and progress.', 0xFFFFD166);
		#end
		addMenuOption('credits', 'CREDITS', 'Meet the creators and contributors.', 0xFFFF4D8D);
		addMenuOption('options', 'OPTIONS', 'Adjust controls, graphics and gameplay settings.', 0xFFFF8C42);

		var yScroll:Float = 0.15;
		bg = new FlxSprite(-80).loadGraphic(Paths.image('menuDesat'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.scrollFactor.set(0, yScroll);
		bg.setGraphicSize(Std.int(bg.width * 1.175));
		bg.updateHitbox();
		bg.screenCenter();
		bg.color = 0xFF14182E;
		add(bg);

		// Dark overlay for clean contrast
		var darkOverlay:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF070913);
		darkOverlay.alpha = 0.55;
		darkOverlay.scrollFactor.set();
		add(darkOverlay);

		camFollow = new FlxObject(0, 0, 1, 1);
		add(camFollow);

		magenta = new FlxSprite(-80).loadGraphic(Paths.image('menuDesat'));
		magenta.antialiasing = ClientPrefs.data.antialiasing;
		magenta.scrollFactor.set(0, yScroll);
		magenta.setGraphicSize(Std.int(magenta.width * 1.175));
		magenta.updateHitbox();
		magenta.screenCenter();
		magenta.visible = false;
		magenta.color = 0xFFfd719b;
		add(magenta);

		// Top & bottom decorative lines
		var topLine:FlxSprite = new FlxSprite(84, 58).makeGraphic(FlxG.width - 114, 2, 0xFF2D3758);
		topLine.scrollFactor.set();
		add(topLine);

		var bottomLine:FlxSprite = new FlxSprite(84, FlxG.height - 56).makeGraphic(FlxG.width - 114, 2, 0xFF2D3758);
		bottomLine.scrollFactor.set();
		add(bottomLine);

		var headerTitle:FlxText = new FlxText(108, 22, 0, "MAIN MENU", 24);
		headerTitle.setFormat(Paths.font("vcr.ttf"), 24, 0xFFEAF0FF, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		headerTitle.scrollFactor.set();
		add(headerTitle);

		// Vertical divider separating far-left Pen sidebar
		var sideDivider:FlxSprite = new FlxSprite(84, 0).makeGraphic(2, FlxG.height, 0xFF242D4A);
		sideDivider.scrollFactor.set();
		add(sideDivider);

		// Create far-left Pen / Editors button
		createPenButton();

		// Create styled menu rows
		var startY:Float = 112;
		var spacing:Float = 82;
		if (optionIds.length <= 5)
		{
			startY = 135;
			spacing = 90;
		}

		for (i in 0...optionIds.length)
		{
			var rowY:Float = startY + (i * spacing);

			var barBg:FlxSprite = new FlxSprite(barBaseX, rowY).makeGraphic(450, 68, 0xFF0D1120);
			barBg.alpha = 0.78;
			barBg.scrollFactor.set();
			add(barBg);
			barBgs.push(barBg);

			var topBorder:FlxSprite = new FlxSprite(barBaseX, rowY).makeGraphic(450, 2, 0xFF232C47);
			topBorder.scrollFactor.set();
			add(topBorder);
			barTopLines.push(topBorder);

			var accent:FlxSprite = new FlxSprite(barBaseX, rowY).makeGraphic(8, 68, optionColors[i]);
			accent.scrollFactor.set();
			add(accent);
			barAccents.push(accent);

			var numStr:String = (i + 1 < 10 ? "0" + (i + 1) : "" + (i + 1));
			var numTxt:FlxText = new FlxText(barBaseX + 390, rowY + 21, 48, numStr, 20);
			numTxt.setFormat(Paths.font("vcr.ttf"), 20, 0xFF56638A, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			numTxt.scrollFactor.set();
			add(numTxt);
			barNums.push(numTxt);

			var labelTxt:FlxText = new FlxText(barBaseX + 26, rowY + 17, 360, optionLabels[i], 28);
			labelTxt.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			labelTxt.scrollFactor.set();
			add(labelTxt);
			barTexts.push(labelTxt);
		}

		// Right-side decorative info panel
		var panelX:Float = 620;
		var panelY:Float = 140;
		var panelW:Int = 610;
		var panelH:Int = 390;

		var panelBg:FlxSprite = new FlxSprite(panelX, panelY).makeGraphic(panelW, panelH, 0xFF0B0F1D);
		panelBg.alpha = 0.75;
		panelBg.scrollFactor.set();
		add(panelBg);

		var panelTopLine:FlxSprite = new FlxSprite(panelX, panelY).makeGraphic(panelW, 3, 0xFF2B3554);
		panelTopLine.scrollFactor.set();
		add(panelTopLine);

		panelAccent = new FlxSprite(panelX, panelY).makeGraphic(panelW, 5, optionColors[0]);
		panelAccent.scrollFactor.set();
		add(panelAccent);

		panelTitle = new FlxText(panelX + 32, panelY + 38, panelW - 64, "", 38);
		panelTitle.setFormat(Paths.font("vcr.ttf"), 38, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		panelTitle.scrollFactor.set();
		add(panelTitle);

		panelDesc = new FlxText(panelX + 32, panelY + 98, panelW - 64, "", 22);
		panelDesc.setFormat(Paths.font("vcr.ttf"), 22, 0xFFB8C4E0, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		panelDesc.scrollFactor.set();
		add(panelDesc);

		// Decorative animated equalizer bars inside the right panel
		for (j in 0...14)
		{
			var eq:FlxSprite = new FlxSprite(panelX + 32 + (j * 38), panelY + 330).makeGraphic(26, 120, 0xFF00E5FF);
			eq.alpha = 0.45;
			eq.origin.set(0, 120);
			eq.scrollFactor.set();
			add(eq);
			eqBars.push(eq);
		}

		// Controls hint
		var hintTxt:FlxText = new FlxText(108, FlxG.height - 38, 0, "[UP/DOWN] Navigate   [ENTER / CLICK] Select   [LEFT PEN] Editors", 16);
		hintTxt.setFormat(Paths.font("vcr.ttf"), 16, 0xFF8C99BD, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hintTxt.scrollFactor.set();
		add(hintTxt);

		// Version info on bottom-right
		var verText:FlxText = new FlxText(FlxG.width - 440, FlxG.height - 38, 415, "Psych Engine v" + psychEngineVersion + " | FNF v" + Application.current.meta.get('version'), 15);
		verText.setFormat(Paths.font("vcr.ttf"), 15, 0xFF8C99BD, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		verText.scrollFactor.set();
		add(verText);

		changeItem();

		#if ACHIEVEMENTS_ALLOWED
		var leDate = Date.now();
		if (leDate.getDay() == 5 && leDate.getHours() >= 18)
			Achievements.unlock('friday_night_play');

		#if MODS_ALLOWED
		Achievements.reloadList();
		#end
		#end

		#if CHECK_FOR_UPDATES
		if (showOutdatedWarning && ClientPrefs.data.checkForUpdates && substates.OutdatedSubState.updateVersion != psychEngineVersion) {
			persistentUpdate = false;
			showOutdatedWarning = false;
			openSubState(new substates.OutdatedSubState());
		}
		#end

		FlxG.camera.follow(camFollow, null, 0.15);
	}

	function addMenuOption(id:String, label:String, desc:String, color:FlxColor)
	{
		optionIds.push(id);
		optionLabels.push(label);
		optionDescs.push(desc);
		optionColors.push(color);
	}

	function createPenButton()
	{
		var bx:Float = 14;
		var by:Float = 290;

		penBtnBorder = new FlxSprite(bx - 2, by - 2).makeGraphic(58, 108, 0xFF32406B);
		penBtnBorder.scrollFactor.set();
		add(penBtnBorder);

		penBtnBg = new FlxSprite(bx, by).makeGraphic(54, 104, 0xFF0E1326);
		penBtnBg.scrollFactor.set();
		add(penBtnBg);

		// Simple pixel-styled Pen icon made of clean rectangles
		var penCap:FlxSprite = new FlxSprite(bx + 24, by + 16).makeGraphic(12, 10, 0xFF00E5FF);
		var penBody:FlxSprite = new FlxSprite(bx + 20, by + 26).makeGraphic(14, 28, 0xFFFFD166);
		var penTip:FlxSprite = new FlxSprite(bx + 17, by + 54).makeGraphic(10, 10, 0xFFFFFFFF);
		var penNib:FlxSprite = new FlxSprite(bx + 14, by + 62).makeGraphic(6, 6, 0xFF00E5FF);

		for (part in [penCap, penBody, penTip, penNib])
		{
			part.scrollFactor.set();
			add(part);
			penIconParts.push(part);
		}

		penLabel = new FlxText(bx - 2, by + 76, 58, "TOOLS", 13);
		penLabel.setFormat(Paths.font("vcr.ttf"), 13, 0xFFAAB8DE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		penLabel.scrollFactor.set();
		add(penLabel);

		penTooltip = new FlxText(92, by + 38, 220, "OPEN EDITORS (7)", 16);
		penTooltip.setFormat(Paths.font("vcr.ttf"), 16, 0xFFFFD166, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		penTooltip.alpha = 0;
		penTooltip.scrollFactor.set();
		add(penTooltip);
	}

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music.volume < 0.8)
			FlxG.sound.music.volume = Math.min(FlxG.sound.music.volume + 0.5 * elapsed, 0.8);

		animTimer += elapsed;

		// Animate menu rows smoothly
		for (i in 0...barBgs.length)
		{
			var isSel:Bool = (i == curSelected && !hoveringPen);
			var targetX:Float = isSel ? (barBaseX + 26) : barBaseX;
			var speed:Float = Math.min(1, elapsed * 12);

			var newX:Float = FlxMath.lerp(barBgs[i].x, targetX, speed);
			barBgs[i].x = newX;
			barTopLines[i].x = newX;
			barAccents[i].x = newX;
			barTexts[i].x = newX + 26;
			barNums[i].x = newX + 390;

			barBgs[i].alpha = FlxMath.lerp(barBgs[i].alpha, isSel ? 0.94 : 0.65, speed);
			barAccents[i].scale.x = FlxMath.lerp(barAccents[i].scale.x, isSel ? 1.6 : 1.0, speed);
		}

		// Animate equalizer decorative bars
		for (j in 0...eqBars.length)
		{
			var wave:Float = 0.25 + 0.75 * Math.abs(Math.sin(animTimer * 3.2 + j * 0.55));
			eqBars[j].scale.y = wave;
			eqBars[j].color = optionColors[curSelected];
		}

		if (!selectedSomethin)
		{
			if (controls.UI_UP_P)
			{
				hoveringPen = false;
				changeItem(-1);
			}

			if (controls.UI_DOWN_P)
			{
				hoveringPen = false;
				changeItem(1);
			}

			var mouseMoved:Bool = (FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0 || FlxG.mouse.justPressed);
			if (mouseMoved)
			{
				FlxG.mouse.visible = true;
				timeNotMoving = 0;
			}
			else
			{
				timeNotMoving += elapsed;
				if (timeNotMoving > 4) FlxG.mouse.visible = false;
			}

			// Check mouse hover over far-left Pen button
			hoveringPen = FlxG.mouse.overlaps(penBtnBg);
			if (hoveringPen)
			{
				penBtnBorder.color = 0xFFFFD166;
				penBtnBg.color = 0xFF1A2347;
				penLabel.color = 0xFFFFD166;
				penTooltip.alpha = FlxMath.lerp(penTooltip.alpha, 1, Math.min(1, elapsed * 14));
			}
			else
			{
				penBtnBorder.color = 0xFF32406B;
				penBtnBg.color = 0xFF0E1326;
				penLabel.color = 0xFFAAB8DE;
				penTooltip.alpha = FlxMath.lerp(penTooltip.alpha, 0, Math.min(1, elapsed * 14));
			}

			// Check mouse hover over menu rows
			var hoveringRow:Int = -1;
			if (!hoveringPen && mouseMoved)
			{
				for (i in 0...barBgs.length)
				{
					if (FlxG.mouse.overlaps(barBgs[i]))
					{
						hoveringRow = i;
						break;
					}
				}
				if (hoveringRow != -1 && hoveringRow != curSelected)
				{
					curSelected = hoveringRow;
					changeItem();
				}
			}

			if (controls.BACK)
			{
				selectedSomethin = true;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new TitleState());
			}

			// Click on far-left Pen button -> open MasterEditorMenu
			if (hoveringPen && FlxG.mouse.justPressed)
			{
				selectedSomethin = true;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('confirmMenu'));
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			else if (controls.ACCEPT || (FlxG.mouse.justPressed && FlxG.mouse.overlaps(barBgs[curSelected])))
			{
				confirmOption();
			}

			#if desktop
			if (controls.justPressed('debug_1'))
			{
				selectedSomethin = true;
				FlxG.mouse.visible = false;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		super.update(elapsed);
	}

	function confirmOption()
	{
		FlxG.sound.play(Paths.sound('confirmMenu'));
		selectedSomethin = true;
		FlxG.mouse.visible = false;

		if (ClientPrefs.data.flashing)
			FlxFlicker.flicker(magenta, 1.1, 0.15, false);

		var option:String = optionIds[curSelected];
		FlxFlicker.flicker(barBgs[curSelected], 1, 0.06, false, false, function(flick:FlxFlicker)
		{
			switch (option)
			{
				case 'story_mode':
					MusicBeatState.switchState(new StoryMenuState());
				case 'freeplay':
					MusicBeatState.switchState(new FreeplayState());
				#if MODS_ALLOWED
				case 'mods':
					MusicBeatState.switchState(new ModsMenuState());
				#end
				#if ACHIEVEMENTS_ALLOWED
				case 'achievements':
					MusicBeatState.switchState(new AchievementsMenuState());
				#end
				case 'credits':
					MusicBeatState.switchState(new CreditsState());
				case 'options':
					MusicBeatState.switchState(new OptionsState());
					OptionsState.onPlayState = false;
					if (PlayState.SONG != null)
					{
						PlayState.SONG.arrowSkin = null;
						PlayState.SONG.splashSkin = null;
						PlayState.stageUI = 'normal';
					}
				default:
					selectedSomethin = false;
			}
		});

		for (i in 0...barBgs.length)
		{
			if (i == curSelected) continue;
			FlxTween.tween(barBgs[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
			FlxTween.tween(barAccents[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
			FlxTween.tween(barTopLines[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
			FlxTween.tween(barTexts[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
			FlxTween.tween(barNums[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
		}
	}

	function changeItem(change:Int = 0)
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, optionIds.length - 1);
		FlxG.sound.play(Paths.sound('scrollMenu'));

		for (i in 0...barTexts.length)
		{
			var isSel:Bool = (i == curSelected);
			barTexts[i].color = isSel ? optionColors[i] : FlxColor.WHITE;
			barNums[i].color = isSel ? optionColors[i] : 0xFF56638A;
			barTopLines[i].color = isSel ? optionColors[i] : 0xFF232C47;
		}

		panelAccent.color = optionColors[curSelected];
		panelTitle.text = optionLabels[curSelected];
		panelTitle.color = optionColors[curSelected];
		panelDesc.text = optionDescs[curSelected];

		camFollow.y = barBgs[curSelected].getGraphicMidpoint().y;
	}
}
