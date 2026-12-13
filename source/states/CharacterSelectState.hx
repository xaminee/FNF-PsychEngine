package states;

import backend.PlayableChar;
import backend.PlayableChar.PlayableCharData;

import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import openfl.geom.Rectangle;

import objects.Character;
import objects.HealthIcon;

class CharacterSelectState extends MusicBeatState
{
	// Industrial Gray Research Lab Palette
	static inline var COL_WALL_1:Int   = 0xFF14171D;
	static inline var COL_WALL_2:Int   = 0xFF1B1F27;
	static inline var COL_PANEL:Int    = 0xFF252A34;
	static inline var COL_PANEL_LT:Int = 0xFF323946;
	static inline var COL_SHADOW:Int   = 0xFF0A0C10;
	static inline var COL_CYAN:Int     = 0xFF00E5FF;
	static inline var COL_ALERT:Int    = 0xFFFF2A55;
	static inline var COL_HAZARD:Int   = 0xFFFFC400;
	static inline var COL_DOOR:Int     = 0xFF222730;
	static inline var COL_DOOR_TRIM:Int = 0xFF353D4B;

	static inline var GRID_COLS:Int = 3;
	static inline var GRID_ROWS:Int = 3;
	static inline var TOTAL_SLOTS:Int = 9;
	static inline var TV_ANGLE:Float = -4.0;

	var chars:Array<PlayableCharData> = [];
	var curSelected:Int = 0;
	var transitioning:Bool = true;

	// Left Lab Diagnostic Panel & Glitch Strips
	var labBars:Array<FlxSprite> = [];
	var glitchStrips:Array<FlxSprite> = [];
	var glitchText:FlxText;

	// Distant Angled CRT / TV Monitor (3x3 Grid)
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

	// Back Button
	var backShadow:FlxSprite;
	var backBg:FlxSprite;
	var backTxt:FlxText;

	// Industrial Blast Doors
	var doorLeft:FlxSprite;
	var doorRight:FlxSprite;
	var doorTrimL:FlxSprite;
	var doorTrimR:FlxSprite;
	var doorSealL:FlxSprite;
	var doorSealR:FlxSprite;
	var doorLabel:FlxText;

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

		// 1. Static Lightweight Steel-Gray Lab Wall (60 FPS)
		var bgSolid = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, COL_WALL_1);
		var tileSize:Int = 64;
		var cols:Int = Math.ceil(FlxG.width / tileSize);
		var rows:Int = Math.ceil(FlxG.height / tileSize);
		for (r in 0...rows)
		{
			for (c in 0...cols)
			{
				if ((r + c) % 2 == 0)
					bgSolid.pixels.fillRect(new Rectangle(c * tileSize, r * tileSize, tileSize, tileSize), COL_WALL_2);
			}
		}
		bgSolid.dirty = true;
		add(bgSolid);

		// Lab Wall Panels & Floor Horizon
		var wallStrip = new FlxSprite(0, 92).makeGraphic(FlxG.width, 3, 0xFF2E3440);
		add(wallStrip);

		var floorLine = new FlxSprite(0, 565).makeGraphic(FlxG.width, 155, 0xFF1A1E26);
		add(floorLine);
		var floorHazard = new FlxSprite(0, 561).makeGraphic(FlxG.width, 5, COL_HAZARD);
		floorHazard.alpha = 0.75;
		add(floorHazard);

		// 2. Left Lab Diagnostic Console (Industrial Gray)
		var leftSh = new FlxSprite(26, 134).makeGraphic(174, 386, FlxColor.WHITE);
		leftSh.color = COL_SHADOW;
		leftSh.antialiasing = aa;
		add(leftSh);

		var labLeftPanel = new FlxSprite(20, 128).makeGraphic(174, 386, FlxColor.WHITE);
		labLeftPanel.color = COL_PANEL;
		labLeftPanel.antialiasing = aa;
		add(labLeftPanel);

		var leftHeader = new FlxSprite(20, 128).makeGraphic(174, 34, COL_PANEL_LT);
		add(leftHeader);

		var leftTitle = new FlxText(24, 136, 166, "LAB // SYS-09", 17);
		leftTitle.setFormat(Paths.font("vcr.ttf"), 17, COL_CYAN, CENTER);
		leftTitle.antialiasing = aa;
		add(leftTitle);

		for (b in 0...6)
		{
			var bar = new FlxSprite(36, 182 + b * 32).makeGraphic(140, 14, FlxColor.WHITE);
			bar.color = (b % 2 == 0) ? 0xFF5A657A : COL_CYAN;
			bar.antialiasing = aa;
			add(bar);
			labBars.push(bar);
		}

		glitchText = new FlxText(28, 390, 158, "SIGNAL: OK\nSYNC: 100%\nUNIT: READY", 15);
		glitchText.setFormat(Paths.font("vcr.ttf"), 15, COL_CYAN, LEFT);
		glitchText.antialiasing = aa;
		add(glitchText);

		// 3. Distant Angled Gray CRT / Lab Monitor
		var tvW:Int = 524;
		var tvH:Int = 434;
		var tvX:Float = tvCenterX - tvW * 0.5;
		var tvY:Float = tvCenterY - tvH * 0.5;

		var standPole = new FlxSprite(tvCenterX - 24, tvCenterY + 190).makeGraphic(48, 80, 0xFF1F242D);
		standPole.antialiasing = aa;
		add(standPole);

		var tvCasingBack = new FlxSprite(tvX + 16, tvY + 14).makeGraphic(tvW, tvH, FlxColor.WHITE);
		tvCasingBack.color = COL_SHADOW;
		tvCasingBack.angle = TV_ANGLE;
		tvCasingBack.antialiasing = aa;
		add(tvCasingBack);

		var tvFrame = new FlxSprite(tvX, tvY).makeGraphic(tvW, tvH, FlxColor.WHITE);
		tvFrame.color = COL_PANEL_LT;
		tvFrame.angle = TV_ANGLE;
		tvFrame.antialiasing = aa;
		add(tvFrame);

		var tvScreen = new FlxSprite(tvCenterX - 242, tvCenterY - 196).makeGraphic(484, 392, FlxColor.WHITE);
		tvScreen.color = 0xFF0C0F14;
		tvScreen.angle = TV_ANGLE;
		tvScreen.antialiasing = aa;
		add(tvScreen);

		var tvLabel = new FlxText(tvX, tvY - 34, tvW, "SUBJECT SELECT // MONITOR", 20);
		tvLabel.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		tvLabel.borderSize = 2;
		tvLabel.angle = TV_ANGLE;
		tvLabel.antialiasing = aa;
		add(tvLabel);

		// 3x3 Grid inside the distant angled Monitor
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

			var localX:Float = (col - 1) * (tileW + gapX);
			var localY:Float = (row - 1) * (tileH + gapY);

			var rotX:Float = tvCenterX + (localX * cosA - localY * sinA);
			var rotY:Float = tvCenterY + (localX * sinA + localY * cosA);

			var sh = new FlxSprite(rotX - tileW * 0.5 + 5, rotY - tileH * 0.5 + 5).makeGraphic(Std.int(tileW), Std.int(tileH), FlxColor.WHITE);
			sh.color = COL_SHADOW;
			sh.angle = TV_ANGLE;
			sh.antialiasing = aa;
			add(sh);
			slotShadows.push(sh);

			var bg = new FlxSprite(rotX - tileW * 0.5, rotY - tileH * 0.5).makeGraphic(Std.int(tileW), Std.int(tileH), FlxColor.WHITE);
			bg.color = COL_PANEL;
			bg.angle = TV_ANGLE;
			bg.antialiasing = aa;
			add(bg);
			slotBgs.push(bg);

			if (i < chars.length)
			{
				Mods.currentModDirectory = chars[i].folder;
				var icon:HealthIcon = new HealthIcon(chars[i].icon, true);
				icon.setGraphicSize(80, 80);
				icon.updateHitbox();
				icon.offset.set(0, 0);
				icon.setPosition(rotX - 40, rotY - 40);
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
				lockTxt.setFormat(Paths.font("vcr.ttf"), 46, 0xFF566073, CENTER);
				lockTxt.angle = TV_ANGLE;
				lockTxt.antialiasing = aa;
				add(lockTxt);
				slotLocks.push(lockTxt);
			}
		}

		// 4. Foreground Right Platform & Standing Character (facing LEFT toward monitor)
		platformShadow = new FlxSprite(826, 572).makeGraphic(400, 40, FlxColor.WHITE);
		platformShadow.color = COL_SHADOW;
		platformShadow.angle = -1.2;
		platformShadow.antialiasing = aa;
		add(platformShadow);

		platformTop = new FlxSprite(820, 566).makeGraphic(400, 40, FlxColor.WHITE);
		platformTop.color = COL_PANEL_LT;
		platformTop.angle = -1.2;
		platformTop.antialiasing = aa;
		add(platformTop);

		charNameBg = new FlxSprite(830, 52).makeGraphic(380, 54, FlxColor.WHITE);
		charNameBg.color = COL_PANEL_LT;
		charNameBg.angle = -1.2;
		charNameBg.antialiasing = aa;
		add(charNameBg);

		charNameTxt = new FlxText(830, 60, 380, "BOYFRIEND", 32);
		charNameTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		charNameTxt.borderSize = 2;
		charNameTxt.angle = -1.2;
		charNameTxt.antialiasing = aa;
		add(charNameTxt);

		charSubTxt = new FlxText(830, 114, 380, "READY", 16);
		charSubTxt.setFormat(Paths.font("vcr.ttf"), 16, COL_CYAN, CENTER);
		charSubTxt.antialiasing = aa;
		add(charSubTxt);

		for (g in 0...5)
		{
			var strip = new FlxSprite(0, 0).makeGraphic(340, 14, FlxColor.WHITE);
			strip.color = (g % 2 == 0) ? COL_ALERT : COL_CYAN;
			strip.visible = false;
			add(strip);
			glitchStrips.push(strip);
		}

		// 5. Clear < BACK Button (Top-Left)
		backShadow = new FlxSprite(28, 26).makeGraphic(160, 48, FlxColor.WHITE);
		backShadow.color = COL_SHADOW;
		backShadow.angle = -1.5;
		backShadow.antialiasing = aa;
		add(backShadow);

		backBg = new FlxSprite(22, 20).makeGraphic(160, 48, FlxColor.WHITE);
		backBg.color = COL_PANEL_LT;
		backBg.angle = -1.5;
		backBg.antialiasing = aa;
		add(backBg);

		backTxt = new FlxText(22, 29, 160, "< BACK", 24);
		backTxt.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		backTxt.borderSize = 2;
		backTxt.angle = -1.5;
		backTxt.antialiasing = aa;
		add(backTxt);

		// Bottom Controls Bar
		var barBg = new FlxSprite(0, FlxG.height - 32).makeGraphic(FlxG.width, 32, COL_SHADOW);
		barBg.alpha = 0.92;
		add(barBg);

		var barTxt = new FlxText(0, FlxG.height - 26, FlxG.width,
			"[ARROWS / MOUSE] SELECT UNIT   |   [ENTER / CLICK] SWITCH & RETURN   |   [ESC] BACK", 15);
		barTxt.setFormat(Paths.font("vcr.ttf"), 15, FlxColor.WHITE, CENTER);
		barTxt.antialiasing = aa;
		add(barTxt);

		loadCharacterPreview();
		updateGridVisuals();

		// 6. Industrial Steel Blast Doors (Start closed, slide open smoothly!)
		doorLeft = new FlxSprite(0, 0).makeGraphic(Std.int(FlxG.width / 2) + 4, FlxG.height, COL_DOOR);
		add(doorLeft);
		doorTrimL = new FlxSprite(Std.int(FlxG.width / 2) - 44, 0).makeGraphic(36, FlxG.height, COL_DOOR_TRIM);
		add(doorTrimL);
		doorSealL = new FlxSprite(Std.int(FlxG.width / 2) - 8, 0).makeGraphic(8, FlxG.height, COL_HAZARD);
		add(doorSealL);

		doorRight = new FlxSprite(Std.int(FlxG.width / 2), 0).makeGraphic(Std.int(FlxG.width / 2) + 4, FlxG.height, COL_DOOR);
		add(doorRight);
		doorTrimR = new FlxSprite(Std.int(FlxG.width / 2) + 8, 0).makeGraphic(36, FlxG.height, COL_DOOR_TRIM);
		add(doorTrimR);
		doorSealR = new FlxSprite(Std.int(FlxG.width / 2), 0).makeGraphic(8, FlxG.height, COL_CYAN);
		add(doorSealR);

		doorLabel = new FlxText(0, FlxG.height * 0.5 - 24, FlxG.width, "LAB SECTOR // ACCESS GRANTED", 28);
		doorLabel.setFormat(Paths.font("vcr.ttf"), 28, COL_CYAN, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		doorLabel.borderSize = 3;
		add(doorLabel);

		openLabDoors();

		FlxG.mouse.visible = true;
		super.create();
	}

	function openLabDoors():Void
	{
		transitioning = true;
		FlxTween.tween(doorLabel, {alpha: 0}, 0.18);
		FlxTween.tween(doorLeft, {x: -FlxG.width / 2 - 20}, 0.42, {ease: FlxEase.expoOut});
		FlxTween.tween(doorTrimL, {x: -64}, 0.42, {ease: FlxEase.expoOut});
		FlxTween.tween(doorSealL, {x: -28}, 0.42, {ease: FlxEase.expoOut});
		FlxTween.tween(doorRight, {x: FlxG.width + 20}, 0.42, {ease: FlxEase.expoOut});
		FlxTween.tween(doorTrimR, {x: FlxG.width + 28}, 0.42, {ease: FlxEase.expoOut});
		FlxTween.tween(doorSealR, {x: FlxG.width + 20}, 0.42, {
			ease: FlxEase.expoOut,
			onComplete: function(_) { transitioning = false; }
		});
	}

	function closeLabDoors(onClosed:Void->Void):Void
	{
		transitioning = true;
		doorLabel.alpha = 0;
		FlxTween.tween(doorLabel, {alpha: 1}, 0.25);
		FlxTween.tween(doorLeft, {x: 0}, 0.34, {ease: FlxEase.expoIn});
		FlxTween.tween(doorTrimL, {x: Std.int(FlxG.width / 2) - 44}, 0.34, {ease: FlxEase.expoIn});
		FlxTween.tween(doorSealL, {x: Std.int(FlxG.width / 2) - 8}, 0.34, {ease: FlxEase.expoIn});
		FlxTween.tween(doorRight, {x: Std.int(FlxG.width / 2)}, 0.34, {ease: FlxEase.expoIn});
		FlxTween.tween(doorTrimR, {x: Std.int(FlxG.width / 2) + 8}, 0.34, {ease: FlxEase.expoIn});
		FlxTween.tween(doorSealR, {x: Std.int(FlxG.width / 2)}, 0.34, {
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
				charPreview.color = 0xFF0B0D12;
				charPreview.alpha = 0.78;
			}
			charNameTxt.text = "LOCKED // ???";
			charNameBg.color = 0xFF2B1822;
			charSubTxt.text = "ERR: DATA CORRUPTED - CANNOT OPEN";
			charSubTxt.color = COL_ALERT;
			glitchText.text = "SIGNAL: ERR!\nSYNC: 00%\nUNIT: LOCKED";
			glitchText.color = COL_ALERT;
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
		charNameBg.color = COL_PANEL_LT;
		platformShadow.color = data.color;
		charSubTxt.text = (data.folder == '') ? "DEFAULT SUBJECT" : "MOD: " + data.folder;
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
			// isPlayer = true already faces LEFT toward the TV monitor!
			charPreview = new Character(0, 0, data.character, true);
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
				slotBgs[i].color = 0xFF3B485E;
				slotShadows[i].color = COL_CYAN;
				slotBgs[i].scale.set(1.06, 1.06);
				slotShadows[i].scale.set(1.06, 1.06);
			}
			else if (isSel && !isUnlocked)
			{
				slotBgs[i].color = 0xFF3D1A28;
				slotShadows[i].color = COL_ALERT;
				slotBgs[i].scale.set(1.04, 1.04);
				slotShadows[i].scale.set(1.04, 1.04);
			}
			else if (isUnlocked)
			{
				slotBgs[i].color = COL_PANEL;
				slotShadows[i].color = COL_SHADOW;
				slotBgs[i].scale.set(1.0, 1.0);
				slotShadows[i].scale.set(1.0, 1.0);
			}
			else
			{
				slotBgs[i].color = 0xFF1A1E26;
				slotShadows[i].color = COL_SHADOW;
				slotBgs[i].scale.set(1.0, 1.0);
				slotShadows[i].scale.set(1.0, 1.0);
			}

			if (slotIcons[i] != null)
			{
				var s:Float = isSel ? 1.12 : 1.0;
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
				labBars[b].color = (FlxG.random.bool(50)) ? COL_ALERT : 0xFF4A2030;
			}
			else
			{
				labBars[b].scale.x = 0.55 + 0.4 * Math.sin(glitchTimer * 3.0 + b * 0.9);
				labBars[b].color = (b % 2 == 0) ? 0xFF5A657A : COL_CYAN;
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
			backBg.color = overBack ? COL_CYAN : COL_PANEL_LT;
			backTxt.color = overBack ? COL_SHADOW : FlxColor.WHITE;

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
