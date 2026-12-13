package states;

import backend.PlayableChar;
import backend.PlayableChar.PlayableCharData;

import openfl.geom.Rectangle;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxSpriteUtil;

import objects.Character;
import options.OptionsState;
import states.editors.MasterEditorMenu;

class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '1.0.4'; // Used for Discord RPC
	public static var curSelected:Int = 0;

	// Arcade Palette
	static inline var COL_BG_1:Int     = 0xFF12081F;
	static inline var COL_BG_2:Int     = 0xFF1A0D2E;
	static inline var COL_PURPLE:Int   = 0xFF5B2EFF;
	static inline var COL_PINK:Int     = 0xFFFF2AA8;
	static inline var COL_CYAN:Int     = 0xFF00F0FF;
	static inline var COL_YELLOW:Int   = 0xFFFFE600;
	static inline var COL_DARK:Int     = 0xFF160B28;
	static inline var COL_DOOR:Int     = 0xFF222730;

	var optionShit:Array<String> = ['story_mode', 'freeplay', 'options', 'mods'];
	var optionLabels:Array<String> = ['STORY', 'FREEPLAY', 'OPTIONS', 'MODS'];

	var cardShadows:Array<FlxSprite> = [];
	var cardBgs:Array<FlxSprite> = [];
	var cardTexts:Array<FlxText> = [];

	// Bottom pills: Credits & Editors
	var creditsBg:FlxSprite;
	var creditsShadow:FlxSprite;
	var editorsBg:FlxSprite;
	var editorsShadow:FlxSprite;

	// Right Character Showcase (clickable to enter Lab!)
	var rightPanelShadow:FlxSprite;
	var rightPanelBg:FlxSprite;
	var charShowcase:Character;
	var charBadgeBg:FlxSprite;
	var charBadgeTxt:FlxText;
	var switchHintTxt:FlxText;

	// Cinematic Lab Doors
	var doorLeft:FlxSprite;
	var doorRight:FlxSprite;
	var doorStripeL:FlxSprite;
	var doorStripeR:FlxSprite;

	var selectedSomethin:Bool = false;

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		PlayableChar.reload();
		persistentUpdate = persistentDraw = true;

		var aa:Bool = ClientPrefs.data.antialiasing;

		// 1. Lightweight Single-Sprite Checkerboard Background (60 FPS)
		var bgSolid = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, COL_BG_1);
		var tileSize:Int = 48;
		var cols:Int = Math.ceil(FlxG.width / tileSize);
		var rows:Int = Math.ceil(FlxG.height / tileSize);
		for (r in 0...rows)
		{
			for (c in 0...cols)
			{
				if ((r + c) % 2 == 0)
					bgSolid.pixels.fillRect(new Rectangle(c * tileSize, r * tileSize, tileSize, tileSize), COL_BG_2);
			}
		}
		bgSolid.dirty = true;
		add(bgSolid);

		// Concentric corner ring accents (matching thumbnail)
		var ringTop = new FlxSprite(520, -90).makeGraphic(220, 220, 0x00000000);
		FlxSpriteUtil.drawCircle(ringTop, 110, 110, 100, 0x00000000, {thickness: 16, color: FlxColor.WHITE});
		FlxSpriteUtil.drawCircle(ringTop, 110, 110, 65, 0x00000000, {thickness: 14, color: COL_PINK});
		ringTop.antialiasing = aa;
		add(ringTop);

		var ringBot = new FlxSprite(-85, FlxG.height - 145).makeGraphic(220, 220, 0x00000000);
		FlxSpriteUtil.drawCircle(ringBot, 110, 110, 100, 0x00000000, {thickness: 16, color: FlxColor.WHITE});
		FlxSpriteUtil.drawCircle(ringBot, 110, 110, 65, 0x00000000, {thickness: 14, color: COL_PINK});
		ringBot.antialiasing = aa;
		add(ringBot);

		// 2. Right Tilted Character Showcase Panel (Hot Pink / Purple)
		var activeChar:PlayableCharData = PlayableChar.currentData;

		rightPanelShadow = new FlxSprite(748, -40).makeGraphic(580, 820, FlxColor.WHITE);
		rightPanelShadow.color = COL_PURPLE;
		rightPanelShadow.angle = -5.5;
		rightPanelShadow.antialiasing = aa;
		add(rightPanelShadow);

		rightPanelBg = new FlxSprite(764, -40).makeGraphic(580, 820, FlxColor.WHITE);
		rightPanelBg.color = (activeChar.id == 'bf') ? COL_PINK : activeChar.color;
		rightPanelBg.angle = -5.5;
		rightPanelBg.antialiasing = aa;
		add(rightPanelBg);

		// Spawn active playable character on the right
		Mods.currentModDirectory = activeChar.folder;
		try
		{
			charShowcase = new Character(0, 0, activeChar.character, true);
			var scale:Float = Math.min(1.12, 430 / Math.max(1, charShowcase.height));
			charShowcase.scale.set(scale, scale);
			charShowcase.updateHitbox();
			charShowcase.setPosition(
				785 + (470 - charShowcase.width) * 0.5,
				590 - charShowcase.height
			);
			charShowcase.antialiasing = aa;
			add(charShowcase);
			charShowcase.dance();
		}
		catch (e:Dynamic)
		{
			trace('MainMenuState: Error loading showcase char: $e');
		}

		// Character Name & Switch Pill on the right
		charBadgeBg = new FlxSprite(830, 594).makeGraphic(360, 50, FlxColor.WHITE);
		charBadgeBg.color = COL_DARK;
		charBadgeBg.angle = -2.0;
		charBadgeBg.antialiasing = aa;
		add(charBadgeBg);

		charBadgeTxt = new FlxText(830, 602, 360, activeChar.name, 26);
		charBadgeTxt.setFormat(Paths.font("vcr.ttf"), 26, COL_YELLOW, CENTER);
		charBadgeTxt.angle = -2.0;
		charBadgeTxt.antialiasing = aa;
		add(charBadgeTxt);

		switchHintTxt = new FlxText(830, 648, 360, "[CLICK / C] SWITCH PLAYER", 16);
		switchHintTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		switchHintTxt.borderSize = 2;
		switchHintTxt.antialiasing = aa;
		add(switchHintTxt);

		// 3. Top-Left "MAIN MENU" Tilted Header (matching thumbnail)
		var titleShadow = new FlxSprite(76, 46).makeGraphic(480, 74, FlxColor.WHITE);
		titleShadow.color = COL_PINK;
		titleShadow.angle = -2.5;
		titleShadow.antialiasing = aa;
		add(titleShadow);

		var titleBg = new FlxSprite(68, 38).makeGraphic(480, 74, FlxColor.WHITE);
		titleBg.color = COL_PURPLE;
		titleBg.angle = -2.5;
		titleBg.antialiasing = aa;
		add(titleBg);

		var titleTxt = new FlxText(68, 52, 480, "MAIN MENU", 44);
		titleTxt.setFormat(Paths.font("vcr.ttf"), 44, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		titleTxt.borderSize = 3;
		titleTxt.angle = -2.5;
		titleTxt.antialiasing = aa;
		add(titleTxt);

		// 4. 2x2 Tilted Arcade Grid (STORY | FREEPLAY / OPTIONS | MODS)
		var startX:Float = 68;
		var startY:Float = 152;
		var cardW:Float = 290;
		var cardH:Float = 148;
		var gapX:Float = 24;
		var gapY:Float = 26;

		for (i in 0...optionShit.length)
		{
			var col:Int = i % 2;
			var row:Int = Math.floor(i / 2);
			var cx:Float = startX + col * (cardW + gapX);
			var cy:Float = startY + row * (cardH + gapY) + (col * 18);

			var sh = new FlxSprite(cx + 10, cy + 10).makeGraphic(Std.int(cardW), Std.int(cardH), FlxColor.WHITE);
			sh.color = COL_PINK;
			sh.angle = -2.5;
			sh.antialiasing = aa;
			add(sh);
			cardShadows.push(sh);

			var bg = new FlxSprite(cx, cy).makeGraphic(Std.int(cardW), Std.int(cardH), FlxColor.WHITE);
			bg.color = COL_PURPLE;
			bg.angle = -2.5;
			bg.antialiasing = aa;
			add(bg);
			cardBgs.push(bg);

			var txt = new FlxText(cx, cy + 48, cardW, optionLabels[i], 40);
			txt.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
			txt.borderSize = 3;
			txt.angle = -2.5;
			txt.antialiasing = aa;
			add(txt);
			cardTexts.push(txt);
		}

		// 5. Bottom Pills: CREDITS & EDITORS [7]
		creditsShadow = new FlxSprite(76, 540).makeGraphic(210, 52, FlxColor.WHITE);
		creditsShadow.color = COL_CYAN;
		creditsShadow.angle = -2.0;
		creditsShadow.antialiasing = aa;
		add(creditsShadow);

		creditsBg = new FlxSprite(70, 534).makeGraphic(210, 52, FlxColor.WHITE);
		creditsBg.color = COL_PURPLE;
		creditsBg.angle = -2.0;
		creditsBg.antialiasing = aa;
		add(creditsBg);

		var credTxt = new FlxText(70, 546, 210, "CREDITS", 24);
		credTxt.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		credTxt.borderSize = 2;
		credTxt.angle = -2.0;
		credTxt.antialiasing = aa;
		add(credTxt);

		editorsShadow = new FlxSprite(308, 540).makeGraphic(230, 52, FlxColor.WHITE);
		editorsShadow.color = COL_YELLOW;
		editorsShadow.angle = -2.0;
		editorsShadow.antialiasing = aa;
		add(editorsShadow);

		editorsBg = new FlxSprite(302, 534).makeGraphic(230, 52, FlxColor.WHITE);
		editorsBg.color = COL_DARK;
		editorsBg.angle = -2.0;
		editorsBg.antialiasing = aa;
		add(editorsBg);

		var edTxt = new FlxText(302, 546, 230, "EDITORS [7]", 22);
		edTxt.setFormat(Paths.font("vcr.ttf"), 22, COL_YELLOW, CENTER);
		edTxt.angle = -2.0;
		edTxt.antialiasing = aa;
		add(edTxt);

		// Version footer
		var verTxt = new FlxText(16, FlxG.height - 26, 520, "Psych Engine v" + psychEngineVersion + " | Arcade Edition", 14);
		verTxt.setFormat(Paths.font("vcr.ttf"), 14, 0xFFAA99CC, LEFT);
		verTxt.antialiasing = aa;
		add(verTxt);

		// 6. Cinematic Lab Doors (hidden offscreen until entering Lab)
		doorLeft = new FlxSprite(-FlxG.width / 2 - 20, 0).makeGraphic(Std.int(FlxG.width / 2) + 4, FlxG.height, COL_DOOR);
		add(doorLeft);
		doorStripeL = new FlxSprite(-20, 0).makeGraphic(10, FlxG.height, COL_YELLOW);
		add(doorStripeL);

		doorRight = new FlxSprite(FlxG.width + 20, 0).makeGraphic(Std.int(FlxG.width / 2) + 4, FlxG.height, COL_DOOR);
		add(doorRight);
		doorStripeR = new FlxSprite(FlxG.width + 20, 0).makeGraphic(10, FlxG.height, COL_CYAN);
		add(doorStripeR);

		changeItem(0);
		FlxG.mouse.visible = true;
		super.create();
	}

	function changeItem(huh:Int = 0):Void
	{
		if (huh != 0)
		{
			curSelected = (curSelected + huh + optionShit.length) % optionShit.length;
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		for (i in 0...optionShit.length)
		{
			var isSel:Bool = (i == curSelected);
			cardBgs[i].color = isSel ? COL_PINK : COL_PURPLE;
			cardShadows[i].color = isSel ? COL_YELLOW : COL_CYAN;
			var s:Float = isSel ? 1.05 : 1.0;
			cardBgs[i].scale.set(s, s);
			cardShadows[i].scale.set(s, s);
			cardTexts[i].scale.set(s, s);
		}
	}

	override function update(elapsed:Float)
	{
		FlxG.camera.zoom = FlxMath.lerp(1, FlxG.camera.zoom, Math.exp(-elapsed * 10));

		if (!selectedSomethin)
		{
			if (controls.UI_LEFT_P) changeItem(-1);
			if (controls.UI_RIGHT_P) changeItem(1);
			if (controls.UI_UP_P) changeItem(-2);
			if (controls.UI_DOWN_P) changeItem(2);

			// Hover effects on bottom pills
			var overCred:Bool = FlxG.mouse.overlaps(creditsBg);
			var overEdit:Bool = FlxG.mouse.overlaps(editorsBg);
			creditsBg.color = overCred ? COL_PINK : COL_PURPLE;
			editorsBg.color = overEdit ? COL_PURPLE : COL_DARK;

			// Hover effect on right character showcase
			var overChar:Bool = FlxG.mouse.overlaps(rightPanelBg) || (charShowcase != null && FlxG.mouse.overlaps(charShowcase));
			switchHintTxt.color = overChar ? COL_YELLOW : FlxColor.WHITE;

			if (FlxG.mouse.justPressed)
			{
				if (overChar)
				{
					openCharacterLab();
					return;
				}
				if (overCred)
				{
					selectedSomethin = true;
					FlxG.sound.play(Paths.sound('confirmMenu'));
					MusicBeatState.switchState(new CreditsState());
					return;
				}
				if (overEdit)
				{
					selectedSomethin = true;
					FlxG.sound.play(Paths.sound('confirmMenu'));
					Mods.loadTopMod();
					MusicBeatState.switchState(new MasterEditorMenu());
					return;
				}

				for (i in 0...optionShit.length)
				{
					if (FlxG.mouse.overlaps(cardBgs[i]))
					{
						if (curSelected == i)
							confirmSelection();
						else
						{
							curSelected = i;
							FlxG.sound.play(Paths.sound('scrollMenu'));
							changeItem(0);
						}
						break;
					}
				}
			}

			if (FlxG.keys.justPressed.C)
			{
				openCharacterLab();
			}
			else if (controls.ACCEPT)
			{
				confirmSelection();
			}
			else if (controls.BACK)
			{
				selectedSomethin = true;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new TitleState());
			}
			#if desktop
			else if (controls.justPressed('debug_1'))
			{
				selectedSomethin = true;
				Mods.loadTopMod();
					MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		super.update(elapsed);
	}

	function openCharacterLab():Void
	{
		selectedSomethin = true;
		FlxG.sound.play(Paths.sound('confirmMenu'));

		if (charShowcase != null)
		{
			if (charShowcase.animation.getByName('hey') != null)
				charShowcase.playAnim('hey', true);
			else if (charShowcase.animation.getByName('singUP') != null)
				charShowcase.playAnim('singUP', true);
		}

		// Close Cinematic Lab Doors, then switch to CharacterSelectState
		FlxTween.tween(doorLeft, {x: 0}, 0.36, {ease: FlxEase.expoIn});
		FlxTween.tween(doorStripeL, {x: Std.int(FlxG.width / 2) - 10}, 0.36, {ease: FlxEase.expoIn});
		FlxTween.tween(doorRight, {x: Std.int(FlxG.width / 2)}, 0.36, {ease: FlxEase.expoIn});
		FlxTween.tween(doorStripeR, {x: Std.int(FlxG.width / 2)}, 0.36, {
			ease: FlxEase.expoIn,
			onComplete: function(_) {
				FlxG.camera.shake(0.004, 0.12);
				MusicBeatState.switchState(new CharacterSelectState());
			}
		});
	}

	function confirmSelection():Void
	{
		selectedSomethin = true;
		FlxG.sound.play(Paths.sound('confirmMenu'));

		var daChoice:String = optionShit[curSelected];
		cardBgs[curSelected].color = COL_YELLOW;
		FlxTween.tween(cardBgs[curSelected].scale, {x: 1.12, y: 1.12}, 0.16, {ease: FlxEase.backOut});
		FlxTween.tween(cardTexts[curSelected].scale, {x: 1.12, y: 1.12}, 0.16, {ease: FlxEase.backOut});

		new FlxTimer().start(0.22, function(_)
		{
			switch (daChoice)
			{
				case 'story_mode':
					MusicBeatState.switchState(new StoryMenuState());
				case 'freeplay':
					MusicBeatState.switchState(new FreeplayState());
				case 'options':
					MusicBeatState.switchState(new OptionsState());
					OptionsState.onPlayState = false;
				case 'mods':
					MusicBeatState.switchState(new ModsMenuState());
			}
		});
	}

	override function beatHit()
	{
		super.beatHit();
		FlxG.camera.zoom = 1.015;
		if (charShowcase != null && !selectedSomethin)
			charShowcase.dance();
	}
}
