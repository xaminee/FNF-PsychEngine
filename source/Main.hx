package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.effects.FlxFlicker;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import lime.app.Application;
import openfl.geom.Rectangle;
import options.OptionsState;
import states.editors.MasterEditorMenu;

class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '1.0.4';
	public static var curSelected:Int = 0;

	var optionShit:Array<String> = [
		'story_mode',
		'freeplay',
		#if MODS_ALLOWED 'mods', #else 'credits', #end
		'options'
	];

	var optionLabels:Array<String> = [
		'STORY MODE',
		'FREEPLAY',
		#if MODS_ALLOWED 'MODS', #else 'CREDITS', #end
		'OPTIONS'
	];

	// 2x2 Grid card elements
	var cardShadows:Array<FlxSprite> = [];
	var cardBodies:Array<FlxSprite> = [];
	var cardTexts:Array<FlxText> = [];
	var cardBasePos:Array<{x:Float, y:Float}> = [];

	// Bottom utility pills (Credits + Editors)
	var utilButtons:Array<{
		id:String,
		shadow:FlxSprite,
		bg:FlxSprite,
		label:FlxText,
		baseY:Float,
		hovered:Bool
	}> = [];

	// Right-side character showcase
	var rightPanelShadow:FlxSprite;
	var rightPanel:FlxSprite;
	var bfShowcase:FlxSprite;

	var selectedSomethin:Bool = false;

	// Palette (Arcade / Persona-inspired)
	static inline var COL_BG_DARK:Int = 0xFF12081F;
	static inline var COL_CHECKER:Int = 0xFF1A0D2E;
	static inline var COL_PURPLE:Int = 0xFF5B2EFF;
	static inline var COL_PINK:Int = 0xFFFF2AA8;
	static inline var COL_CYAN:Int = 0xFF00F0FF;
	static inline var COL_YELLOW:Int = 0xFFFFE600;
	static inline var COL_SHADOW:Int = 0xFF090312;

	override function create()
	{
		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		FlxG.mouse.visible = true;
		persistentUpdate = persistentDraw = true;

		// 1. Lightweight single-sprite checkerboard background (drawn once = 0 FPS cost)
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

		// 2. Right-side tilted showcase panel + BF
		rightPanelShadow = new FlxSprite(778, -60).makeGraphic(560, 860, COL_CYAN);
		rightPanelShadow.angle = -4;
		rightPanelShadow.scrollFactor.set(0, 0);
		add(rightPanelShadow);

		rightPanel = new FlxSprite(792, -60).makeGraphic(560, 860, COL_PINK);
		rightPanel.angle = -4;
		rightPanel.scrollFactor.set(0, 0);
		add(rightPanel);

		bfShowcase = new FlxSprite(820, 175);
		bfShowcase.frames = Paths.getSparrowAtlas('characters/BOYFRIEND');
		bfShowcase.animation.addByPrefix('idle', 'BF idle dance', 24, false);
		bfShowcase.animation.addByPrefix('hey', 'BF HEY!!', 24, false);
		bfShowcase.animation.play('idle');
		bfShowcase.scale.set(0.95, 0.95);
		bfShowcase.updateHitbox();
		bfShowcase.antialiasing = ClientPrefs.data.antialiasing;
		bfShowcase.scrollFactor.set(0, 0);
		add(bfShowcase);

		// 3. Top-left tilted MAIN MENU banner
		var headerShadow:FlxSprite = new FlxSprite(68, 52).makeGraphic(380, 74, COL_PINK);
		headerShadow.angle = -3.5;
		headerShadow.scrollFactor.set(0, 0);
		add(headerShadow);

		var headerBg:FlxSprite = new FlxSprite(60, 44).makeGraphic(380, 74, COL_PURPLE);
		headerBg.angle = -3.5;
		headerBg.scrollFactor.set(0, 0);
		add(headerBg);

		var headerTxt:FlxText = new FlxText(60, 56, 380, "MAIN MENU", 40);
		headerTxt.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		headerTxt.borderSize = 3;
		headerTxt.angle = -3.5;
		headerTxt.scrollFactor.set(0, 0);
		add(headerTxt);

		// 4. 2x2 Tilted Arcade Grid
		var startX:Float = 65;
		var startY:Float = 175;
		var cardW:Int = 310;
		var cardH:Int = 148;
		var gapX:Float = 34;
		var gapY:Float = 32;

		for (i in 0...optionShit.length)
		{
			var col:Int = i % 2;
			var row:Int = Std.int(i / 2);

			var cx:Float = startX + col * (cardW + gapX) + (row * 22);
			var cy:Float = startY + row * (cardH + gapY) + (col * 14);
			cardBasePos.push({x: cx, y: cy});

			var shadow:FlxSprite = new FlxSprite(cx + 10, cy + 10).makeGraphic(cardW, cardH, FlxColor.WHITE);
			shadow.color = COL_PINK;
			shadow.angle = -3.5;
			shadow.scrollFactor.set(0, 0);
			add(shadow);
			cardShadows.push(shadow);

			var body:FlxSprite = new FlxSprite(cx, cy).makeGraphic(cardW, cardH, FlxColor.WHITE);
			body.color = COL_PURPLE;
			body.angle = -3.5;
			body.scrollFactor.set(0, 0);
			add(body);
			cardBodies.push(body);

			var txt:FlxText = new FlxText(cx, cy + (cardH * 0.5) - 20, cardW, optionLabels[i], 34);
			txt.setFormat(Paths.font("vcr.ttf"), 34, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
			txt.borderSize = 3;
			txt.angle = -3.5;
			txt.scrollFactor.set(0, 0);
			add(txt);
			cardTexts.push(txt);
		}

		// 5. Sleek Bottom Utility Pills (CREDITS + EDITORS [7])
		var utilY:Float = 558;
		#if MODS_ALLOWED
		createUtilButton('credits', 105, utilY, 210, 52, "CREDITS", COL_PURPLE);
		createUtilButton('editors', 335, utilY + 8, 250, 52, "EDITORS [7]", 0xFF251247);
		#else
		createUtilButton('editors', 105, utilY, 250, 52, "EDITORS [7]", 0xFF251247);
		#end

		// 6. Version tag in bottom-right
		var verText:FlxText = new FlxText(FlxG.width - 310, FlxG.height - 32, 294, "Psych Engine v" + psychEngineVersion, 16);
		verText.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		verText.borderSize = 2;
		verText.scrollFactor.set(0, 0);
		add(verText);

		changeItem(0);

		super.create();
	}

	function createUtilButton(id:String, x:Float, y:Float, w:Int, h:Int, text:String, fillColor:Int)
	{
		var shadow:FlxSprite = new FlxSprite(x + 6, y + 6).makeGraphic(w, h, FlxColor.WHITE);
		shadow.color = COL_CYAN;
		shadow.angle = -3;
		shadow.scrollFactor.set(0, 0);
		add(shadow);

		var bg:FlxSprite = new FlxSprite(x, y).makeGraphic(w, h, FlxColor.WHITE);
		bg.color = fillColor;
		bg.angle = -3;
		bg.scrollFactor.set(0, 0);
		add(bg);

		var label:FlxText = new FlxText(x, y + (h * 0.5) - 12, w, text, 20);
		label.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_SHADOW);
		label.borderSize = 2;
		label.angle = -3;
		label.scrollFactor.set(0, 0);
		add(label);

		utilButtons.push({
			id: id,
			shadow: shadow,
			bg: bg,
			label: label,
			baseY: y,
			hovered: false
		});
	}

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null)
		{
			if (FlxG.sound.music.volume < 0.8)
				FlxG.sound.music.volume += 0.5 * elapsed;
			Conductor.songPosition = FlxG.sound.music.time;
		}

		// Smooth beat-bop return
		FlxG.camera.zoom = FlxMath.lerp(1, FlxG.camera.zoom, FlxMath.bound(1 - (elapsed * 6), 0, 1));

		if (!selectedSomethin)
		{
			// 2x2 Grid Keyboard Navigation
			if (controls.UI_LEFT_P)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'));
				changeItem(-1);
			}
			if (controls.UI_RIGHT_P)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'));
				changeItem(1);
			}
			if (controls.UI_UP_P)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'));
				changeItem(-2);
			}
			if (controls.UI_DOWN_P)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'));
				changeItem(2);
			}

			// Mouse wheel support
			if (FlxG.mouse.wheel >= 1)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'));
				changeItem(-1);
			}
			else if (FlxG.mouse.wheel <= -1)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'));
				changeItem(1);
			}

			// Mouse hover + click on 2x2 Grid
			for (i in 0...cardBodies.length)
			{
				if (FlxG.mouse.overlaps(cardBodies[i]))
				{
					if ((FlxG.mouse.deltaX != 0 || FlxG.mouse.deltaY != 0) && curSelected != i)
					{
						FlxG.sound.play(Paths.sound('scrollMenu'));
						curSelected = i;
						changeItem(0);
					}
					if (FlxG.mouse.justPressed)
					{
						confirmSelection();
						break;
					}
				}
			}

			// Mouse hover + click on Bottom Utility Pills
			for (btn in utilButtons)
			{
				var isOver:Bool = FlxG.mouse.overlaps(btn.bg);
				if (isOver != btn.hovered)
				{
					btn.hovered = isOver;
					if (isOver)
					{
						FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
						btn.bg.color = COL_PINK;
						btn.shadow.color = COL_YELLOW;
						FlxTween.cancelTweensOf(btn.bg);
						FlxTween.tween(btn.bg, {y: btn.baseY - 4}, 0.1, {ease: FlxEase.quadOut});
						FlxTween.cancelTweensOf(btn.label);
						FlxTween.tween(btn.label, {y: btn.baseY + (52 * 0.5) - 16}, 0.1, {ease: FlxEase.quadOut});
					}
					else
					{
						btn.bg.color = (btn.id == 'editors') ? 0xFF251247 : COL_PURPLE;
						btn.shadow.color = COL_CYAN;
						FlxTween.cancelTweensOf(btn.bg);
						FlxTween.tween(btn.bg, {y: btn.baseY}, 0.1, {ease: FlxEase.quadOut});
						FlxTween.cancelTweensOf(btn.label);
						FlxTween.tween(btn.label, {y: btn.baseY + (52 * 0.5) - 12}, 0.1, {ease: FlxEase.quadOut});
					}
				}

				if (isOver && FlxG.mouse.justPressed)
				{
					selectedSomethin = true;
					FlxG.sound.play(Paths.sound('confirmMenu'));
					if (btn.id == 'editors')
						MusicBeatState.switchState(new MasterEditorMenu());
					else
						MusicBeatState.switchState(new CreditsState());
					break;
				}
			}

			if (!selectedSomethin)
			{
				if (controls.BACK || FlxG.mouse.justPressedRight)
				{
					selectedSomethin = true;
					FlxG.sound.play(Paths.sound('cancelMenu'));
					MusicBeatState.switchState(new TitleState());
				}

				if (controls.ACCEPT)
				{
					confirmSelection();
				}
				#if desktop
				else if (controls.justPressed('debug_1'))
				{
					selectedSomethin = true;
					MusicBeatState.switchState(new MasterEditorMenu());
				}
				#end
			}
		}

		super.update(elapsed);
	}

	override function beatHit()
	{
		super.beatHit();

		if (!selectedSomethin)
		{
			FlxG.camera.zoom = 1.015;
			if (bfShowcase != null && bfShowcase.animation.curAnim != null && bfShowcase.animation.curAnim.name != 'hey')
				bfShowcase.animation.play('idle', true);
		}
	}

	function changeItem(huh:Int = 0)
	{
		curSelected += huh;
		if (curSelected >= optionShit.length)
			curSelected = curSelected % optionShit.length;
		if (curSelected < 0)
			curSelected = optionShit.length + (curSelected % optionShit.length);
		if (curSelected >= optionShit.length)
			curSelected = 0;

		for (i in 0...cardBodies.length)
		{
			var isSel:Bool = (i == curSelected);
			var base = cardBasePos[i];

			FlxTween.cancelTweensOf(cardBodies[i]);
			FlxTween.cancelTweensOf(cardShadows[i]);
			FlxTween.cancelTweensOf(cardTexts[i]);

			if (isSel)
			{
				cardBodies[i].color = COL_PINK;
				cardShadows[i].color = COL_YELLOW;
				cardTexts[i].color = FlxColor.WHITE;

				FlxTween.tween(cardBodies[i], {x: base.x - 4, y: base.y - 6}, 0.14, {ease: FlxEase.backOut});
				FlxTween.tween(cardBodies[i].scale, {x: 1.06, y: 1.06}, 0.14, {ease: FlxEase.backOut});
				FlxTween.tween(cardShadows[i], {x: base.x + 10, y: base.y + 8}, 0.14, {ease: FlxEase.backOut});
				FlxTween.tween(cardShadows[i].scale, {x: 1.06, y: 1.06}, 0.14, {ease: FlxEase.backOut});
				FlxTween.tween(cardTexts[i], {x: base.x - 4, y: base.y + (148 * 0.5) - 26}, 0.14, {ease: FlxEase.backOut});
				FlxTween.tween(cardTexts[i].scale, {x: 1.08, y: 1.08}, 0.14, {ease: FlxEase.backOut});
			}
			else
			{
				cardBodies[i].color = COL_PURPLE;
				cardShadows[i].color = COL_PINK;
				cardTexts[i].color = 0xFFE2D4FF;

				FlxTween.tween(cardBodies[i], {x: base.x, y: base.y}, 0.14, {ease: FlxEase.quadOut});
				FlxTween.tween(cardBodies[i].scale, {x: 1.0, y: 1.0}, 0.14, {ease: FlxEase.quadOut});
				FlxTween.tween(cardShadows[i], {x: base.x + 10, y: base.y + 10}, 0.14, {ease: FlxEase.quadOut});
				FlxTween.tween(cardShadows[i].scale, {x: 1.0, y: 1.0}, 0.14, {ease: FlxEase.quadOut});
				FlxTween.tween(cardTexts[i], {x: base.x, y: base.y + (148 * 0.5) - 20}, 0.14, {ease: FlxEase.quadOut});
				FlxTween.tween(cardTexts[i].scale, {x: 1.0, y: 1.0}, 0.14, {ease: FlxEase.quadOut});
			}
		}
	}

	function confirmSelection()
	{
		selectedSomethin = true;
		FlxG.sound.play(Paths.sound('confirmMenu'));

		if (bfShowcase != null)
			bfShowcase.animation.play('hey', true);

		for (i in 0...cardBodies.length)
		{
			if (i != curSelected)
			{
				FlxTween.tween(cardBodies[i], {alpha: 0}, 0.3, {ease: FlxEase.quadOut});
				FlxTween.tween(cardShadows[i], {alpha: 0}, 0.3, {ease: FlxEase.quadOut});
				FlxTween.tween(cardTexts[i], {alpha: 0}, 0.3, {ease: FlxEase.quadOut});
			}
			else
			{
				FlxFlicker.flicker(cardBodies[i], 0.85, 0.06, false, false, function(flick:FlxFlicker)
				{
					switch (optionShit[curSelected])
					{
						case 'story_mode':
							MusicBeatState.switchState(new StoryMenuState());
						case 'freeplay':
							MusicBeatState.switchState(new FreeplayState());
						#if MODS_ALLOWED
						case 'mods':
							MusicBeatState.switchState(new ModsMenuState());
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
					}
				});
			}
		}
	}
}
