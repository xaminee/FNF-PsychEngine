package states;

import flixel.FlxObject;
import flixel.effects.FlxFlicker;
import flixel.util.FlxSpriteUtil;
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

	var cardBgs:Array<FlxSprite> = [];
	var cardGlows:Array<FlxSprite> = [];
	var cardCircles:Array<FlxSprite> = [];
	var cardTexts:Array<FlxText> = [];
	var cardNums:Array<FlxText> = [];
	var cardBaseX:Float = 108;

	var bg:FlxSprite;
	var magenta:FlxSprite;
	var camFollow:FlxObject;
	var targetBgColor:FlxColor = 0xFF00E5FF;

	// Background particles
	var particles:Array<FlxSprite> = [];
	var particleSpeeds:Array<Float> = [];

	// Right-side orbital showcase
	var orbitAura:FlxSprite;
	var orbitOuter:FlxSprite;
	var orbitInner:FlxSprite;
	var orbitCore:FlxSprite;
	var showcaseTitle:FlxText;
	var showcaseDescBg:FlxSprite;
	var showcaseDesc:FlxText;

	// Far-left Pen / Editors button
	var penBtnBg:FlxSprite;
	var penBtnGlow:FlxSprite;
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

		var yScroll:Float = 0.12;
		bg = new FlxSprite(-80).loadGraphic(Paths.image('menuDesat'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.scrollFactor.set(0, yScroll);
		bg.setGraphicSize(Std.int(bg.width * 1.175));
		bg.updateHitbox();
		bg.screenCenter();
		bg.color = 0xFF14182E;
		add(bg);

		var darkOverlay:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF070912);
		darkOverlay.alpha = 0.62;
		darkOverlay.scrollFactor.set();
		add(darkOverlay);

		// Floating circular particles
		for (i in 0...12)
		{
			var sz:Int = FlxG.random.int(6, 14);
			var p:FlxSprite = new FlxSprite(FlxG.random.float(100, FlxG.width - 40), FlxG.random.float(0, FlxG.height)).makeGraphic(sz, sz, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawCircle(p, sz / 2, sz / 2, sz / 2, 0xFFFFFFFF);
			p.alpha = FlxG.random.float(0.12, 0.35);
			p.scrollFactor.set();
			add(p);
			particles.push(p);
			particleSpeeds.push(FlxG.random.float(20, 50));
		}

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

		// Vertical separator for far-left Pen sidebar
		var sideDivider:FlxSprite = new FlxSprite(84, 24).makeGraphic(2, FlxG.height - 48, 0xFF2B3556);
		sideDivider.alpha = 0.65;
		sideDivider.scrollFactor.set();
		add(sideDivider);

		// Header pill & decorative line
		var headerTitle:FlxText = new FlxText(108, 22, 0, "MAIN MENU", 26);
		headerTitle.setFormat(Paths.font("vcr.ttf"), 26, 0xFFEAF0FF, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		headerTitle.scrollFactor.set();
		add(headerTitle);

		var headerLine:FlxSprite = new FlxSprite(108, 56).makeGraphic(460, 2, 0xFF2D3758);
		headerLine.scrollFactor.set();
		add(headerLine);

		createPenButton();

		// Right-side artistic orbital showcase
		var centerX:Float = 925;
		var centerY:Float = 310;

		orbitAura = new FlxSprite(centerX - 240, centerY - 240).makeGraphic(480, 480, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(orbitAura, 240, 240, 220, 0xFFFFFFFF);
		orbitAura.alpha = 0.10;
		orbitAura.scrollFactor.set();
		add(orbitAura);

		orbitOuter = new FlxSprite(centerX - 190, centerY - 190).makeGraphic(380, 380, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(orbitOuter, 190, 190, 178, FlxColor.TRANSPARENT, {thickness: 3, color: 0xFFFFFFFF});
		FlxSpriteUtil.drawCircle(orbitOuter, 190, 12, 8, 0xFFFFFFFF);
		orbitOuter.alpha = 0.55;
		orbitOuter.scrollFactor.set();
		add(orbitOuter);

		orbitInner = new FlxSprite(centerX - 140, centerY - 140).makeGraphic(280, 280, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(orbitInner, 140, 140, 128, FlxColor.TRANSPARENT, {thickness: 2, color: 0xFFFFFFFF});
		FlxSpriteUtil.drawCircle(orbitInner, 140, 268, 6, 0xFFFFFFFF);
		orbitInner.alpha = 0.45;
		orbitInner.scrollFactor.set();
		add(orbitInner);

		orbitCore = new FlxSprite(centerX - 95, centerY - 95).makeGraphic(190, 190, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(orbitCore, 95, 95, 90, 0xFF0D1224, {thickness: 3, color: 0xFFFFFFFF});
		orbitCore.alpha = 0.85;
		orbitCore.scrollFactor.set();
		add(orbitCore);

		showcaseTitle = new FlxText(centerX - 260, centerY - 26, 520, "", 42);
		showcaseTitle.setFormat(Paths.font("vcr.ttf"), 42, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		showcaseTitle.scrollFactor.set();
		add(showcaseTitle);

		showcaseDescBg = new FlxSprite(centerX - 255, centerY + 195).makeGraphic(510, 74, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(showcaseDescBg, 0, 0, 510, 74, 24, 24, 0xFF0C1020, {thickness: 2, color: 0xFF2D3758});
		showcaseDescBg.alpha = 0.82;
		showcaseDescBg.scrollFactor.set();
		add(showcaseDescBg);

		showcaseDesc = new FlxText(centerX - 235, centerY + 214, 470, "", 19);
		showcaseDesc.setFormat(Paths.font("vcr.ttf"), 19, 0xFFD4DFF7, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		showcaseDesc.scrollFactor.set();
		add(showcaseDesc);

		// Rounded Pill Menu Rows
		var startY:Float = 102;
		var spacing:Float = 84;
		if (optionIds.length <= 5)
		{
			startY = 126;
			spacing = 94;
		}

		for (i in 0...optionIds.length)
		{
			var rowY:Float = startY + (i * spacing);
			var cardW:Int = 440;
			var cardH:Int = 66;

			var glow:FlxSprite = new FlxSprite(cardBaseX - 3, rowY - 3).makeGraphic(cardW + 6, cardH + 6, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawRoundRect(glow, 0, 0, cardW + 6, cardH + 6, 30, 30, optionColors[i]);
			glow.alpha = 0;
			glow.scrollFactor.set();
			add(glow);
			cardGlows.push(glow);

			var cardBg:FlxSprite = new FlxSprite(cardBaseX, rowY).makeGraphic(cardW, cardH, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawRoundRect(cardBg, 0, 0, cardW, cardH, 28, 28, 0xFF0D1120, {thickness: 2, color: 0xFF2A3454});
			cardBg.alpha = 0.85;
			cardBg.scrollFactor.set();
			add(cardBg);
			cardBgs.push(cardBg);

			var circleBadge:FlxSprite = new FlxSprite(cardBaseX + 12, rowY + 11).makeGraphic(44, 44, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawCircle(circleBadge, 22, 22, 20, optionColors[i]);
			circleBadge.scrollFactor.set();
			add(circleBadge);
			cardCircles.push(circleBadge);

			var numStr:String = (i + 1 < 10 ? "0" + (i + 1) : "" + (i + 1));
			var numTxt:FlxText = new FlxText(cardBaseX + 12, rowY + 21, 44, numStr, 18);
			numTxt.setFormat(Paths.font("vcr.ttf"), 18, 0xFF080B14, CENTER);
			numTxt.scrollFactor.set();
			add(numTxt);
			cardNums.push(numTxt);

			var labelTxt:FlxText = new FlxText(cardBaseX + 72, rowY + 17, 350, optionLabels[i], 28);
			labelTxt.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			labelTxt.scrollFactor.set();
			add(labelTxt);
			cardTexts.push(labelTxt);
		}

		// Footer hint & version
		var hintTxt:FlxText = new FlxText(108, FlxG.height - 34, 0, "[UP/DOWN] Navigate   [ENTER / CLICK] Select   [LEFT PEN] Editors", 15);
		hintTxt.setFormat(Paths.font("vcr.ttf"), 15, 0xFF8C99BD, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hintTxt.scrollFactor.set();
		add(hintTxt);

		var verText:FlxText = new FlxText(FlxG.width - 440, FlxG.height - 34, 415, "Psych Engine v" + psychEngineVersion + " | FNF v" + Application.current.meta.get('version'), 15);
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
		var by:Float = 295;

		penBtnGlow = new FlxSprite(bx - 3, by - 3).makeGraphic(62, 112, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(penBtnGlow, 0, 0, 62, 112, 24, 24, 0xFFFFD166);
		penBtnGlow.alpha = 0;
		penBtnGlow.scrollFactor.set();
		add(penBtnGlow);

		penBtnBg = new FlxSprite(bx, by).makeGraphic(56, 106, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(penBtnBg, 0, 0, 56, 106, 22, 22, 0xFF0E1326, {thickness: 2, color: 0xFF32406B});
		penBtnBg.scrollFactor.set();
		add(penBtnBg);

		var penCap:FlxSprite = new FlxSprite(bx + 25, by + 16).makeGraphic(12, 10, 0xFF00E5FF);
		var penBody:FlxSprite = new FlxSprite(bx + 21, by + 26).makeGraphic(14, 28, 0xFFFFD166);
		var penTip:FlxSprite = new FlxSprite(bx + 18, by + 54).makeGraphic(10, 10, 0xFFFFFFFF);
		var penNib:FlxSprite = new FlxSprite(bx + 15, by + 62).makeGraphic(6, 6, 0xFF00E5FF);

		for (part in [penCap, penBody, penTip, penNib])
		{
			part.scrollFactor.set();
			add(part);
			penIconParts.push(part);
		}

		penLabel = new FlxText(bx - 2, by + 76, 60, "TOOLS", 13);
		penLabel.setFormat(Paths.font("vcr.ttf"), 13, 0xFFAAB8DE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		penLabel.scrollFactor.set();
		add(penLabel);

		penTooltip = new FlxText(94, by + 40, 220, "OPEN EDITORS (7)", 16);
		penTooltip.setFormat(Paths.font("vcr.ttf"), 16, 0xFFFFD166, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		penTooltip.alpha = 0;
		penTooltip.scrollFactor.set();
		add(penTooltip);
	}

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null)
		{
			Conductor.songPosition = FlxG.sound.music.time;
			if (FlxG.sound.music.volume < 0.8)
				FlxG.sound.music.volume = Math.min(FlxG.sound.music.volume + 0.5 * elapsed, 0.8);
		}

		animTimer += elapsed;
		var speed:Float = Math.min(1, elapsed * 12);

		// Smoothly tint background toward active option color
		var darkTarget:FlxColor = FlxColor.interpolate(0xFF0D1021, targetBgColor, 0.25);
		bg.color = FlxColor.interpolate(bg.color, darkTarget, Math.min(1, elapsed * 5));

		// Rotate orbital rings and recover beat pop
		orbitOuter.angle += 20 * elapsed;
		orbitInner.angle -= 30 * elapsed;
		orbitOuter.scale.x = FlxMath.lerp(orbitOuter.scale.x, 1.0, Math.min(1, elapsed * 8));
		orbitOuter.scale.y = orbitOuter.scale.x;
		orbitInner.scale.x = FlxMath.lerp(orbitInner.scale.x, 1.0, Math.min(1, elapsed * 8));
		orbitInner.scale.y = orbitInner.scale.x;
		orbitAura.alpha = FlxMath.lerp(orbitAura.alpha, 0.11, Math.min(1, elapsed * 6));

		for (i in 0...particles.length)
		{
			particles[i].y -= particleSpeeds[i] * elapsed;
			particles[i].x += Math.sin(animTimer * 1.4 + i) * 12 * elapsed;
			particles[i].color = targetBgColor;
			if (particles[i].y < -20)
			{
				particles[i].y = FlxG.height + 15;
				particles[i].x = FlxG.random.float(100, FlxG.width - 40);
			}
		}

		// Animate rounded menu pills
		for (i in 0...cardBgs.length)
		{
			var isSel:Bool = (i == curSelected && !hoveringPen);
			var targetX:Float = isSel ? (cardBaseX + 32) : cardBaseX;
			var newX:Float = FlxMath.lerp(cardBgs[i].x, targetX, speed);

			cardBgs[i].x = newX;
			cardGlows[i].x = newX - 3;
			cardCircles[i].x = newX + 12;
			cardNums[i].x = newX + 12;
			cardTexts[i].x = newX + 72;

			cardBgs[i].alpha = FlxMath.lerp(cardBgs[i].alpha, isSel ? 0.96 : 0.72, speed);
			cardGlows[i].alpha = FlxMath.lerp(cardGlows[i].alpha, isSel ? 0.42 : 0.0, speed);
			cardCircles[i].alpha = FlxMath.lerp(cardCircles[i].alpha, isSel ? 1.0 : 0.55, speed);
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

			hoveringPen = FlxG.mouse.overlaps(penBtnBg);
			if (hoveringPen)
			{
				penBtnGlow.alpha = FlxMath.lerp(penBtnGlow.alpha, 0.45, speed);
				penLabel.color = 0xFFFFD166;
				penTooltip.alpha = FlxMath.lerp(penTooltip.alpha, 1, speed);
			}
			else
			{
				penBtnGlow.alpha = FlxMath.lerp(penBtnGlow.alpha, 0, speed);
				penLabel.color = 0xFFAAB8DE;
				penTooltip.alpha = FlxMath.lerp(penTooltip.alpha, 0, speed);
			}

			var hoveringRow:Int = -1;
			if (!hoveringPen && mouseMoved)
			{
				for (i in 0...cardBgs.length)
				{
					if (FlxG.mouse.overlaps(cardBgs[i]))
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

			if (hoveringPen && FlxG.mouse.justPressed)
			{
				selectedSomethin = true;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('confirmMenu'));
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			else if (controls.ACCEPT || (FlxG.mouse.justPressed && FlxG.mouse.overlaps(cardBgs[curSelected])))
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

	override function beatHit()
	{
		super.beatHit();
		if (orbitOuter != null) orbitOuter.scale.set(1.06, 1.06);
		if (orbitInner != null) orbitInner.scale.set(1.08, 1.08);
		if (orbitAura != null) orbitAura.alpha = 0.22;
	}

	function confirmOption()
	{
		FlxG.sound.play(Paths.sound('confirmMenu'));
		selectedSomethin = true;
		FlxG.mouse.visible = false;

		if (ClientPrefs.data.flashing)
			FlxFlicker.flicker(magenta, 1.1, 0.15, false);

		var option:String = optionIds[curSelected];
		FlxFlicker.flicker(cardBgs[curSelected], 1, 0.06, false, false, function(flick:FlxFlicker)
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

		for (i in 0...cardBgs.length)
		{
			if (i == curSelected) continue;
			FlxTween.tween(cardBgs[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
			FlxTween.tween(cardGlows[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
			FlxTween.tween(cardCircles[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
			FlxTween.tween(cardTexts[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
			FlxTween.tween(cardNums[i], {alpha: 0}, 0.35, {ease: FlxEase.quadOut});
		}
	}

	function changeItem(change:Int = 0)
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, optionIds.length - 1);
		FlxG.sound.play(Paths.sound('scrollMenu'));

		targetBgColor = optionColors[curSelected];

		for (i in 0...cardTexts.length)
		{
			var isSel:Bool = (i == curSelected);
			cardTexts[i].color = isSel ? optionColors[i] : FlxColor.WHITE;
		}

		orbitAura.color = targetBgColor;
		orbitOuter.color = targetBgColor;
		orbitInner.color = targetBgColor;
		orbitCore.color = targetBgColor;

		showcaseTitle.text = optionLabels[curSelected];
		showcaseTitle.color = targetBgColor;
		showcaseDesc.text = optionDescs[curSelected];

		camFollow.y = cardBgs[curSelected].getGraphicMidpoint().y;
	}
}
