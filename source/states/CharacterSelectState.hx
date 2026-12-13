package states;

import backend.PlayableChar;
import backend.PlayableChar.PlayableCharData;

import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxGridOverlay;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;

import objects.Character;
import objects.HealthIcon;

class CharacterSelectState extends MusicBeatState
{
	// Lab / Arcade Palette
	static inline var COL_BG_1:Int     = 0xFF0E081A;
	static inline var COL_BG_2:Int     = 0xFF170D2B;
	static inline var COL_PURPLE:Int   = 0xFF5B2EFF;
	static inline var COL_PINK:Int     = 0xFFFF2AA8;
	static inline var COL_CYAN:Int     = 0xFF00F0FF;
	static inline var COL_YELLOW:Int   = 0xFFFFE600;
	static inline var COL_DARK:Int     = 0xFF130B22;
	static inline var COL_DOOR:Int     = 0xFF1E1333;

	static inline var GRID_COLS:Int = 3;
	static inline var GRID_ROWS:Int = 3;
	static inline var TOTAL_SLOTS:Int = 9;
	static inline var TV_ANGLE:Float = -4.5;

	var chars:Array<PlayableCharData> = [];
	var curSelected:Int = 0;
	var transitioning:Bool = true;

	// Lab left decor & glitch strips
	var labLeftPanel:FlxSprite;
	var labBars:Array<FlxSprite> = [];
	var glitchStrips:Array<FlxSprite> = [];
	var glitchText:FlxText;

	// Distant angled TV monitor (3x3 Grid)
	var tvCasingBack:FlxSprite;
	var tvFrame:FlxSprite;
	var tvScreen:FlxSprite;
	var tvCenterX:Float = 495;
	var tvCenterY:Float = 335;

	var slotBgs:Array<FlxSprite> = [];
	var slotShadows:Array<FlxSprite> = [];
	var slotIcons:Array<HealthIcon> = [];
	var slotLocks:Array<FlxText> = [];

	// Foreground Right Character
	var platformShadow:FlxSprite;
	var platformTop:FlxSprite;
	var charPreview:Character;
	var charBaseX:Float = 0;
	var charBaseY:Float = 0;
	var charNameBg:FlxSprite;
	var charNameTxt:FlxText;
	var charSubTxt:FlxText;

	// Back button
	var backShadow:FlxSprite;
	var backBg:FlxSprite;
	var backTxt:FlxText;

	// Cinematic Lab Doors
	var doorLeft:FlxSprite;
	var doorRight:FlxSprite;
	var doorStripeL:FlxSprite;
	var doorStripeR:FlxSprite;

	var checkerBg:FlxBackdrop;
	var glitchTimer:Float = 0;

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();
		persistentUpdate = persistentDraw = true;

		var aa:Bool = ClientPrefs.data.antialiasing;
		chars = PlayableChar.reload();

		curSelected = 0;
		for (i in 0...chars.length)
		{
			if (chars[i].id == PlayableChar.currentId)
			{
				curSelected = i;
				break;
			}
		}

		// 1. Lab Background
		var bgSolid = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, COL_BG_1);
		add(bgSolid);

		checkerBg = new FlxBackdrop(FlxGridOverlay.createGrid(64, 64, 128, 128, true, COL_BG_2, 0x0));
		checkerBg.velocity.set(16, 16);
		checkerBg.antialiasing = aa;
		add(checkerBg);

		// Floor horizon line for Lab depth
		var floorLine = new FlxSprite(0, 565).makeGraphic(FlxG.width, 155, 0xFF190F2E);
		add(floorLine);
		var floorNeon = new FlxSprite(0, 563).makeGraphic(FlxG.width, 4, COL_PURPLE);
		add(floorNeon);

		// 2. Left Lab Diagnostic / Glitch Decor Panel
		var leftSh = new FlxSprite(26, 134).makeGraphic(174, 386, FlxColor.WHITE);
		leftSh.color = COL_DARK;
		leftSh.antialiasing = aa;
		add(leftSh);

		labLeftPanel = new FlxSprite(20, 128).makeGraphic(174, 386, FlxColor.WHITE);
		labLeftPanel.color = 0xFF1B1033;
		labLeftPanel.antialiasing = aa;
		add(labLeftPanel);

		var leftTitle = new FlxText(24, 140, 166, "LAB // SYS-09", 17);
		leftTitle.setFormat(Paths.font("vcr.ttf"), 17, COL_CYAN, CENTER);
		leftTitle.antialiasing = aa;
		add(leftTitle);

		for (b in 0...6)
		{
			var bar = new FlxSprite(36, 178 + b * 32).makeGraphic(140, 16, FlxColor.WHITE);
			bar.color = (b % 2 == 0) ? COL_PURPLE : COL_CYAN;
			bar.antialiasing = aa;
			add(bar);
			labBars.push(bar);
		}

		glitchText = new FlxText(28, 384, 158, "SIGNAL: OK\nSYNC: 100%\nUNIT: READY", 15);
		glitchText.setFormat(Paths.font("vcr.ttf"), 15, COL_CYAN, LEFT);
		glitchText.antialiasing = aa;
		add(glitchText);

		// 3. Distant Angled CRT / TV Monitor (Large & tilted back in depth)
		var tvW:Int = 524;
		var tvH:Int = 434;
		var tvX:Float = tvCenterX - tvW * 0.5;
		var tvY:Float = tvCenterY - tvH * 0.5;

		// Stand pole connecting TV to floor for distant depth
		var standPole = new FlxSprite(tvCenterX - 24, tvCenterY + 190).makeGraphic(48, 80, 0xFF23163B);
		standPole.antialiasing = aa;
		add(standPole);

		tvCasingBack = new FlxSprite(tvX + 16, tvY + 14).makeGraphic(tvW, tvH, FlxColor.WHITE);
		tvCasingBack.color = 0xFF10081E;
		tvCasingBack.angle = TV_ANGLE;
		tvCasingBack.antialiasing = aa;
		add(tvCasingBack);

		tvFrame = new FlxSprite(tvX, tvY).makeGraphic(tvW, tvH, FlxColor.WHITE);
		tvFrame.color = 0xFF2B1C47;
		tvFrame.angle = TV_ANGLE;
		tvFrame.antialiasing = aa;
		add(tvFrame);

		tvScreen = new FlxSprite(tvCenterX - 242, tvCenterY - 196).makeGraphic(484, 392, FlxColor.WHITE);
		tvScreen.color = 0xFF0A0514;
		tvScreen.angle = TV_ANGLE;
		tvScreen.antialiasing = aa;
		add(tvScreen);

		var tvLabel = new FlxText(tvX, tvY - 34, tvW, "CHARACTER SELECT // MONITOR", 20);
		tvLabel.setFormat(Paths.font("vcr.ttf"), 20, COL_CYAN, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		tvLabel.borderSize = 2;
		tvLabel.angle = TV_ANGLE;
		tvLabel.antialiasing = aa;
		add(tvLabel);

		// 3x3 Grid rotated to match the exact TV_ANGLE
		var tileW:Float = 126;
		var tileH:Float = 106;
		var gapX:Float = 18;
		var gapY:Float = 14;
		var rad:Float = TV_ANGLE * Math.PI / 180.0;
		var cosA:Float = Math.cos(rad);
		var sinA:Float = Math.sin(rad);

		for (i in 0...TOTAL_SLOTS)
		{
			var col:Int = i % GRID_COLS;
			var row:Int = Math.floor(i / GRID_COLS);

			// Local offset relative to TV center
			var localX:Float = (col - 1) * (tileW + gapX);
			var localY:Float = (row - 1) * (tileH + gapY);

			var rotX:Float = tvCenterX + (localX * cosA - localY * sinA);
			var rotY:Float = tvCenterY + (localX * sinA + localY * cosA);

			var sh = new FlxSprite(rotX - tileW * 0.5 + 5, rotY - tileH * 0.5 + 5).makeGraphic(Std.int(tileW), Std.int(tileH), FlxColor.WHITE);
			sh.color = COL_DARK;
			sh.angle = TV_ANGLE;
			sh.antialiasing = aa;
			add(sh);
			slotShadows.push(sh);

			var bg = new FlxSprite(rotX - tileW * 0.5, rotY - tileH * 0.5).makeGraphic(Std.int(tileW), Std.int(tileH), FlxColor.WHITE);
			bg.color = COL_PURPLE;
			bg.angle = TV_ANGLE;
			bg.antialiasing = aa;
			add(bg);
			slotBgs.push(bg);

			if (i < chars.length)
			{
				Mods.currentModDirectory = chars[i].folder;
				var icon:HealthIcon = new HealthIcon(chars[i].icon, true);
				icon.setGraphicSize(82, 82);
				icon.updateHitbox();
				icon.setPosition(rotX - icon.width * 0.5, rotY - icon.height * 0.5);
				icon.angle = TV_ANGLE;
				icon.antialiasing = aa;
				add(icon);
				slotIcons.push(icon);
				slotLocks.push(null);
			}
			else
			{
				slotIcons.push(null);
				var lockTxt = new FlxText(rotX - tileW * 0.5, rotY - 26, tileW, "?", 46);
				lockTxt.setFormat(Paths.font("vcr.ttf"), 46, 0xFF6B5299, CENTER);
				lockTxt.angle = TV_ANGLE;
				lockTxt.antialiasing = aa;
				add(lockTxt);
				slotLocks.push(lockTxt);
			}
		}

		// Subtle TV scanlines matching TV_ANGLE
		var scanTex = FlxGridOverlay.createGrid(484, 3, 484, 6, true, 0x22000000, 0x00000000);
		var scanlines = new FlxSprite(tvCenterX - 242, tvCenterY - 196).loadGraphic(scanTex);
		scanlines.setGraphicSize(484, 392);
		scanlines.updateHitbox();
		scanlines.angle = TV_ANGLE;
		scanlines.antialiasing = aa;
		add(scanlines);

		// 4. Foreground Right Platform & Standing Character (closer to camera)
		platformShadow = new FlxSprite(826, 572).makeGraphic(400, 44, FlxColor.WHITE);
		platformShadow.color = COL_PINK;
		platformShadow.angle = -1.2;
		platformShadow.antialiasing = aa;
		add(platformShadow);

		platformTop = new FlxSprite(820, 566).makeGraphic(400, 44, FlxColor.WHITE);
		platformTop.color = COL_PURPLE;
		platformTop.angle = -1.2;
		platformTop.antialiasing = aa;
		add(platformTop);

		charNameBg = new FlxSprite(830, 52).makeGraphic(380, 54, FlxColor.WHITE);
		charNameBg.color = COL_PURPLE;
		charNameBg.angle = -1.2;
		charNameBg.antialiasing = aa;
		add(charNameBg);

		charNameTxt = new FlxText(830, 60, 380, "BOYFRIEND", 32);
		charNameTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		charNameTxt.borderSize = 2;
		charNameTxt.angle = -1.2;
		charNameTxt.antialiasing = aa;
		add(charNameTxt);

		charSubTxt = new FlxText(830, 114, 380, "READY", 16);
		charSubTxt.setFormat(Paths.font("vcr.ttf"), 16, COL_CYAN, CENTER);
		charSubTxt.antialiasing = aa;
		add(charSubTxt);

		// Glitch strips over the character when hovering locked slots
		for (g in 0...5)
		{
			var strip = new FlxSprite(0, 0).makeGraphic(340, 14, FlxColor.WHITE);
			strip.color = (g % 2 == 0) ? COL_PINK : COL_CYAN;
			strip.visible = false;
			add(strip);
			glitchStrips.push(strip);
		}

		// 5. Clear BACK Button (Top-Left)
		backShadow = new FlxSprite(28, 26).makeGraphic(160, 48, FlxColor.WHITE);
		backShadow.color = COL_PINK;
		backShadow.angle = -1.5;
		backShadow.antialiasing = aa;
		add(backShadow);

		backBg = new FlxSprite(22, 20).makeGraphic(160, 48, FlxColor.WHITE);
		backBg.color = COL_PURPLE;
		backBg.angle = -1.5;
		backBg.antialiasing = aa;
		add(backBg);

		backTxt = new FlxText(22, 29, 160, "< BACK", 24);
		backTxt.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		backTxt.borderSize = 2;
		backTxt.angle = -1.5;
		backTxt.antialiasing = aa;
		add(backTxt);

		// Bottom Controls Bar
		var barBg = new FlxSprite(0, FlxG.height - 32).makeGraphic(FlxG.width, 32, COL_DARK);
		barBg.alpha = 0.92;
		add(barBg);

		var barTxt = new FlxText(0, FlxG.height - 26, FlxG.width,
			"[ARROWS / MOUSE] SELECT UNIT   |   [ENTER / CLICK] SWITCH & RETURN   |   [ESC] BACK", 15);
		barTxt.setFormat(Paths.font("vcr.ttf"), 15, FlxColor.WHITE, CENTER);
		barTxt.antialiasing = aa;
		add(barTxt);

		loadCharacterPreview();
		updateGridVisuals();

		// 6. Cinematic Lab Doors (Start closed, slide open smoothly)
		doorLeft = new FlxSprite(0, 0).makeGraphic(Std.int(FlxG.width / 2) + 4, FlxG.height, COL_DOOR);
		add(doorLeft);
		doorStripeL = new FlxSprite(Std.int(FlxG.width / 2) - 10, 0).makeGraphic(10, FlxG.height, COL_CYAN);
		add(doorStripeL);

		doorRight = new FlxSprite(Std.int(FlxG.width / 2), 0).makeGraphic(Std.int(FlxG.width / 2) + 4, FlxG.height, COL_DOOR);
		add(doorRight);
		doorStripeR = new FlxSprite(Std.int(FlxG.width / 2), 0).makeGraphic(10, FlxG.height, COL_PINK);
		add(doorStripeR);

		openLabDoors();

		FlxG.mouse.visible = true;
		super.create();
	}

	function openLabDoors():Void
	{
		transitioning = true;
		FlxTween.tween(doorLeft, {x: -FlxG.width / 2 - 20}, 0.42, {ease: FlxEase.expoOut});
		FlxTween.tween(doorStripeL, {x: -20}, 0.42, {ease: FlxEase.expoOut});
		FlxTween.tween(doorRight, {x: FlxG.width + 20}, 0.42, {ease: FlxEase.expoOut});
		FlxTween.tween(doorStripeR, {x: FlxG.width + 20}, 0.42, {
			ease: FlxEase.expoOut,
			onComplete: function(_) { transitioning = false; }
		});
	}

	function closeLabDoors(onClosed:Void->Void):Void
	{
		transitioning = true;
		FlxTween.tween(doorLeft, {x: 0}, 0.34, {ease: FlxEase.expoIn});
		FlxTween.tween(doorStripeL, {x: Std.int(FlxG.width / 2) - 10}, 0.34, {ease: FlxEase.expoIn});
		FlxTween.tween(doorRight, {x: Std.int(FlxG.width / 2)}, 0.34, {ease: FlxEase.expoIn});
		FlxTween.tween(doorStripeR, {x: Std.int(FlxG.width / 2)}, 0.34, {
			ease: FlxEase.expoIn,
			onComplete: function(_) {
				FlxG.camera.shake(0.004, 0.12);
				onClosed();
			}
		});
	}

	function loadCharacterPreview():Void
	{
		var isLocked:Bool = (curSelected >= chars.length);

		if (isLocked)
		{
			if (charPreview == null)
				spawnPreviewChar(chars[0]);

			if (charPreview != null)
			{
				charPreview.color = 0xFF12081F;
				charPreview.alpha = 0.78;
			}
			charNameTxt.text = "LOCKED // ???";
			charNameBg.color = 0xFF33184A;
			charSubTxt.text = "ERR: DATA CORRUPTED - CANNOT OPEN";
			charSubTxt.color = COL_PINK;
			glitchText.text = "SIGNAL: ERR!\nSYNC: 00%\nUNIT: LOCKED";
			glitchText.color = COL_PINK;
			return;
		}

		var data:PlayableCharData = chars[curSelected];
		spawnPreviewChar(data);

		if (charPreview != null)
		{
			charPreview.color = FlxColor.WHITE;
			charPreview.alpha = 1.0;
		}

		for (strip in glitchStrips)
			strip.visible = false;

		charNameTxt.text = data.name;
		charNameBg.color = data.color;
		platformShadow.color = data.color;
		charSubTxt.text = (data.folder == '') ? "DEFAULT CHARACTER" : "MOD: " + data.folder;
		charSubTxt.color = COL_CYAN;
		glitchText.text = "SIGNAL: OK\nSYNC: 100%\nUNIT: READY";
		glitchText.color = COL_CYAN;
	}

	function spawnPreviewChar(data:PlayableCharData):Void
	{
		if (charPreview != null)
		{
			remove(charPreview, true);
			charPreview.destroy();
			charPreview = null;
		}

		Mods.currentModDirectory = data.folder;
		try
		{
			charPreview = new Character(0, 0, data.character, true);
			charPreview.flipX = !charPreview.flipX;
			var targetScale:Float = Math.min(1.12, 385 / Math.max(1, charPreview.height));
			charPreview.scale.set(targetScale, targetScale);
			charPreview.updateHitbox();
			charBaseX = 820 + (400 - charPreview.width) * 0.5;
			charBaseY = 582 - charPreview.height;
			charPreview.setPosition(charBaseX, charBaseY);
			charPreview.antialiasing = ClientPrefs.data.antialiasing;
			insert(members.indexOf(glitchStrips[0]), charPreview);
			charPreview.dance();
		}
		catch (e:Dynamic)
		{
			trace('CharacterSelectState: Failed loading preview for ${data.character}: $e');
		}
	}

	function updateGridVisuals():Void
	{
		for (i in 0...TOTAL_SLOTS)
		{
			var isSel:Bool = (i == curSelected);
			var isUnlocked:Bool = (i < chars.length);

			if (isSel && isUnlocked)
			{
				slotBgs[i].color = COL_PINK;
				slotShadows[i].color = COL_YELLOW;
				slotBgs[i].scale.set(1.06, 1.06);
				slotShadows[i].scale.set(1.06, 1.06);
			}
			else if (isSel && !isUnlocked)
			{
				slotBgs[i].color = 0xFF4A103D;
				slotShadows[i].color = COL_PINK;
				slotBgs[i].scale.set(1.04, 1.04);
				slotShadows[i].scale.set(1.04, 1.04);
			}
			else if (isUnlocked)
			{
				slotBgs[i].color = COL_PURPLE;
				slotShadows[i].color = COL_CYAN;
				slotBgs[i].scale.set(1.0, 1.0);
				slotShadows[i].scale.set(1.0, 1.0);
			}
			else
			{
				slotBgs[i].color = 0xFF1A1030;
				slotShadows[i].color = COL_DARK;
				slotBgs[i].scale.set(1.0, 1.0);
				slotShadows[i].scale.set(1.0, 1.0);
			}

			if (slotIcons[i] != null)
			{
				var s:Float = isSel ? 1.15 : 1.0;
				slotIcons[i].scale.set(s, s);
			}
		}
	}

	function changeGrid(dx:Int, dy:Int):Void
	{
		var col:Int = curSelected % GRID_COLS;
		var row:Int = Math.floor(curSelected / GRID_COLS);

		col = (col + dx + GRID_COLS) % GRID_COLS;
		row = (row + dy + GRID_ROWS) % GRID_ROWS;

		var next:Int = row * GRID_COLS + col;
		if (next != curSelected)
		{
			curSelected = next;
			FlxG.sound.play(Paths.sound('scrollMenu'));
			loadCharacterPreview();
			updateGridVisuals();
		}
	}

	override function update(elapsed:Float)
	{
		FlxG.camera.zoom = FlxMath.lerp(1, FlxG.camera.zoom, Math.exp(-elapsed * 10));

		glitchTimer += elapsed;
		var isLockedHover:Bool = (curSelected >= chars.length);

		for (b in 0...labBars.length)
		{
			if (isLockedHover)
			{
				labBars[b].scale.x = FlxG.random.float(0.2, 1.0);
				labBars[b].color = (FlxG.random.bool(50)) ? COL_PINK : 0xFF4A103D;
			}
			else
			{
				labBars[b].scale.x = 0.55 + 0.4 * Math.sin(glitchTimer * 3.0 + b * 0.9);
				labBars[b].color = (b % 2 == 0) ? COL_PURPLE : COL_CYAN;
			}
		}

		if (isLockedHover && !transitioning)
		{
			if (charPreview != null)
			{
				charPreview.x = charBaseX + FlxG.random.float(-6, 6);
				charPreview.y = charBaseY + FlxG.random.float(-2, 2);
				charPreview.alpha = FlxG.random.bool(75) ? 0.72 : 0.35;
			}

			for (g in 0...glitchStrips.length)
			{
				var strip = glitchStrips[g];
				strip.visible = FlxG.random.bool(65);
				if (strip.visible)
				{
					strip.x = FlxG.random.float(810, 950);
					strip.y = FlxG.random.float(210, 540);
					strip.scale.x = FlxG.random.float(0.3, 1.1);
					strip.scale.y = FlxG.random.float(0.4, 1.2);
				}
			}
		}
		else if (charPreview != null)
		{
			charPreview.x = charBaseX;
			charPreview.y = charBaseY;
			for (strip in glitchStrips) strip.visible = false;
		}

		if (!transitioning)
		{
			if (controls.UI_LEFT_P) changeGrid(-1, 0);
			if (controls.UI_RIGHT_P) changeGrid(1, 0);
			if (controls.UI_UP_P) changeGrid(0, -1);
			if (controls.UI_DOWN_P) changeGrid(0, 1);

			var overBack:Bool = FlxG.mouse.overlaps(backBg);
			backBg.color = overBack ? COL_PINK : COL_PURPLE;
			backShadow.color = overBack ? COL_YELLOW : COL_CYAN;

			if (FlxG.mouse.justPressed)
			{
				if (overBack)
				{
					goBack();
					return;
				}

				for (i in 0...TOTAL_SLOTS)
				{
					if (FlxG.mouse.overlaps(slotBgs[i]))
					{
						if (curSelected == i)
							confirmCharacter();
						else
						{
							curSelected = i;
							FlxG.sound.play(Paths.sound('scrollMenu'));
							loadCharacterPreview();
							updateGridVisuals();
						}
						break;
					}
				}
			}

			if (controls.ACCEPT)
			{
				confirmCharacter();
			}
			else if (controls.BACK)
			{
				goBack();
			}
		}

		super.update(elapsed);
	}

	function confirmCharacter():Void
	{
		if (curSelected >= chars.length)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			FlxG.camera.shake(0.006, 0.15);
			return;
		}

		PlayableChar.select(chars[curSelected]);
		FlxG.sound.play(Paths.sound('confirmMenu'));

		if (charPreview != null)
		{
			if (charPreview.animation.getByName('hey') != null)
				charPreview.playAnim('hey', true);
			else if (charPreview.animation.getByName('singUP') != null)
				charPreview.playAnim('singUP', true);
		}

		transitioning = true;
		new FlxTimer().start(0.35, function(_)
		{
			closeLabDoors(function()
			{
				MusicBeatState.switchState(new MainMenuState());
			});
		});
	}

	function goBack():Void
	{
		FlxG.sound.play(Paths.sound('cancelMenu'));
		closeLabDoors(function()
		{
			MusicBeatState.switchState(new MainMenuState());
		});
	}

	override function beatHit()
	{
		super.beatHit();
		FlxG.camera.zoom = 1.015;
		if (charPreview != null && curSelected < chars.length)
			charPreview.dance();
	}
}
