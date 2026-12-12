package states;

import backend.WeekData;

import flixel.input.keyboard.FlxKey;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.frames.FlxFrame;
import flixel.group.FlxGroup;
import flixel.input.gamepad.FlxGamepad;
import flixel.util.FlxSpriteUtil;
import haxe.Json;

import openfl.Assets;
import openfl.display.Bitmap;
import openfl.display.BitmapData;

import shaders.ColorSwap;

import states.StoryMenuState;
import states.MainMenuState;

typedef TitleData =
{
	var titlex:Float;
	var titley:Float;
	var startx:Float;
	var starty:Float;
	var gfx:Float;
	var gfy:Float;
	var backgroundSprite:String;
	var bpm:Float;
	
	@:optional var animation:String;
	@:optional var dance_left:Array<Int>;
	@:optional var dance_right:Array<Int>;
	@:optional var idle:Bool;
}

class TitleState extends MusicBeatState
{
	public static var muteKeys:Array<FlxKey> = [FlxKey.ZERO];
	public static var volumeDownKeys:Array<FlxKey> = [FlxKey.NUMPADMINUS, FlxKey.MINUS];
	public static var volumeUpKeys:Array<FlxKey> = [FlxKey.NUMPADPLUS, FlxKey.PLUS];

	public static var initialized:Bool = false;

	var credGroup:FlxGroup = new FlxGroup();
	var textGroup:FlxGroup = new FlxGroup();
	var blackScreen:FlxSprite;
	var credTextShit:Alphabet;
	var ngSpr:FlxSprite;

	var curWacky:Array<String> = [];

	#if TITLE_SCREEN_EASTER_EGG
	final easterEggKeys:Array<String> = [
		'SHADOW', 'RIVEREN', 'BBPANZU', 'PESSY'
	];
	final allowedKeys:String = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
	var easterEggKeysBuffer:String = '';
	#end

	override public function create():Void
	{
		Paths.clearStoredMemory();
		super.create();
		Paths.clearUnusedMemory();

		if(!initialized)
		{
			ClientPrefs.loadPrefs();
			Language.reloadPhrases();
		}

		curWacky = FlxG.random.getObject(getIntroTextShit());

		if(!initialized)
		{
			if(FlxG.save.data != null && FlxG.save.data.fullscreen)
			{
				FlxG.fullscreen = FlxG.save.data.fullscreen;
			}
			persistentUpdate = true;
			persistentDraw = true;
		}

		if (FlxG.save.data.weekCompleted != null)
		{
			StoryMenuState.weekCompleted = FlxG.save.data.weekCompleted;
		}

		FlxG.mouse.visible = true;
		#if FREEPLAY
		MusicBeatState.switchState(new FreeplayState());
		#elseif CHARTING
		MusicBeatState.switchState(new ChartingState());
		#else
		if(FlxG.save.data.flashing == null && !FlashingState.leftState)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new FlashingState());
		}
		else
			startIntro();
		#end
	}

	var logoBl:FlxSprite;
	var bfDance:FlxSprite;
	var swagShader:ColorSwap = null;

	// Artistic background & UI elements
	var auraCyan:FlxSprite;
	var auraPink:FlxSprite;
	var ringOuter:FlxSprite;
	var ringInner:FlxSprite;
	var particles:Array<FlxSprite> = [];
	var particleSpeeds:Array<Float> = [];
	var enterPillBg:FlxSprite;
	var enterPillGlow:FlxSprite;
	var enterText:FlxText;
	var animTimer:Float = 0;

	function startIntro()
	{
		persistentUpdate = true;
		if (!initialized && FlxG.sound.music == null)
			FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);

		loadJsonData();
		Conductor.bpm = musicBPM;

		// 1. Deep night background
		var bgBase:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF080A14);
		add(bgBase);

		// 2. Soft glowing circular auras (Cyan & Magenta)
		auraCyan = new FlxSprite(680, 120).makeGraphic(560, 560, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(auraCyan, 280, 280, 260, 0xFF00E5FF);
		auraCyan.alpha = 0.12;
		add(auraCyan);

		auraPink = new FlxSprite(-120, -100).makeGraphic(500, 500, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(auraPink, 250, 250, 230, 0xFFFF2E93);
		auraPink.alpha = 0.10;
		add(auraPink);

		// 3. Floating glowing particles
		for (i in 0...14)
		{
			var size:Int = FlxG.random.int(6, 14);
			var p:FlxSprite = new FlxSprite(FlxG.random.float(40, FlxG.width - 40), FlxG.random.float(0, FlxG.height)).makeGraphic(size, size, FlxColor.TRANSPARENT, true);
			var pColor:FlxColor = (i % 2 == 0) ? 0xFF00E5FF : 0xFFFF4D8D;
			FlxSpriteUtil.drawCircle(p, size / 2, size / 2, size / 2, pColor);
			p.alpha = FlxG.random.float(0.18, 0.5);
			add(p);
			particles.push(p);
			particleSpeeds.push(FlxG.random.float(25, 65));
		}

		// 4. Subtle diagonal accent ribbon behind BF
		var diagRibbon:FlxSprite = new FlxSprite(520, -120).makeGraphic(440, 1000, 0xFF10162B);
		diagRibbon.angle = 14;
		diagRibbon.alpha = 0.75;
		add(diagRibbon);

		// 5. Concentric rotating rings behind Boyfriend
		ringOuter = new FlxSprite(720, 150).makeGraphic(440, 440, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(ringOuter, 220, 220, 205, FlxColor.TRANSPARENT, {thickness: 4, color: 0xFF00E5FF});
		FlxSpriteUtil.drawCircle(ringOuter, 220, 24, 10, 0xFF00E5FF);
		ringOuter.alpha = 0.55;
		add(ringOuter);

		ringInner = new FlxSprite(770, 200).makeGraphic(340, 340, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(ringInner, 170, 170, 155, FlxColor.TRANSPARENT, {thickness: 3, color: 0xFFFF4D8D});
		FlxSpriteUtil.drawCircle(ringInner, 170, 325, 8, 0xFFFFD166);
		ringInner.alpha = 0.6;
		add(ringInner);

		// 6. Boyfriend (BF Idle) replacing GF
		bfDance = new FlxSprite(760, 245);
		bfDance.antialiasing = ClientPrefs.data.antialiasing;
		bfDance.frames = Paths.getSparrowAtlas('characters/BOYFRIEND');
		if (bfDance.frames != null)
		{
			bfDance.animation.addByPrefix('idle', 'BF idle dance', 24, false);
			bfDance.animation.addByPrefix('hey', 'BF HEY!!', 24, false);
			bfDance.animation.play('idle');
		}
		bfDance.scale.set(1.05, 1.05);
		bfDance.updateHitbox();
		add(bfDance);

		// 7. FNF Logo framed on the left
		logoBl = new FlxSprite(45, 45);
		logoBl.frames = Paths.getSparrowAtlas('logoBumpin');
		logoBl.antialiasing = ClientPrefs.data.antialiasing;
		logoBl.animation.addByPrefix('bump', 'logo bumpin', 24, false);
		logoBl.animation.play('bump');
		logoBl.scale.set(0.84, 0.84);
		logoBl.updateHitbox();
		add(logoBl);

		if(ClientPrefs.data.shaders)
		{
			swagShader = new ColorSwap();
			logoBl.shader = swagShader.shader;
		}

		// 8. Rounded "PRESS ENTER" pill badge
		var pillX:Float = 88;
		var pillY:Float = 555;
		var pillW:Int = 460;
		var pillH:Int = 68;

		enterPillGlow = new FlxSprite(pillX - 4, pillY - 4).makeGraphic(pillW + 8, pillH + 8, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(enterPillGlow, 0, 0, pillW + 8, pillH + 8, 34, 34, 0xFF00E5FF);
		enterPillGlow.alpha = 0.45;
		add(enterPillGlow);

		enterPillBg = new FlxSprite(pillX, pillY).makeGraphic(pillW, pillH, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(enterPillBg, 0, 0, pillW, pillH, 30, 30, 0xFF101526, {thickness: 3, color: 0xFF00E5FF});
		add(enterPillBg);

		enterText = new FlxText(pillX, pillY + 18, pillW, "PRESS ENTER TO START", 26);
		enterText.setFormat(Paths.font("vcr.ttf"), 26, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(enterText);

		// Intro credits overlay (on top)
		blackScreen = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackScreen.scale.set(FlxG.width, FlxG.height);
		blackScreen.updateHitbox();
		credGroup.add(blackScreen);

		credTextShit = new Alphabet(0, 0, "", true);
		credTextShit.screenCenter();
		credTextShit.visible = false;

		ngSpr = new FlxSprite(0, FlxG.height * 0.52).loadGraphic(Paths.image('newgrounds_logo'));
		ngSpr.visible = false;
		ngSpr.setGraphicSize(Std.int(ngSpr.width * 0.8));
		ngSpr.updateHitbox();
		ngSpr.screenCenter(X);
		ngSpr.antialiasing = ClientPrefs.data.antialiasing;

		add(credGroup);
		add(ngSpr);

		if (initialized)
			skipIntro();
		else
			initialized = true;
	}

	var musicBPM:Float = 102;

	function loadJsonData()
	{
		if(Paths.fileExists('images/gfDanceTitle.json', TEXT))
		{
			var titleRaw:String = Paths.getTextFromFile('images/gfDanceTitle.json');
			if(titleRaw != null && titleRaw.length > 0)
			{
				try
				{
					var titleJSON:TitleData = tjson.TJSON.parse(titleRaw);
					musicBPM = titleJSON.bpm;
				}
				catch(e:haxe.Exception)
				{
					trace('[WARN] Title JSON might broken, ignoring issue...');
				}
			}
		}
	}

	function getIntroTextShit():Array<Array<String>>
	{
		#if MODS_ALLOWED
		var firstArray:Array<String> = Mods.mergeAllTextsNamed('data/introText.txt');
		#else
		var fullText:String = Assets.getText(Paths.txt('introText'));
		var firstArray:Array<String> = fullText.split('\n');
		#end
		var swagGoodArray:Array<Array<String>> = [];

		for (i in firstArray)
		{
			swagGoodArray.push(i.split('--'));
		}

		return swagGoodArray;
	}

	var transitioning:Bool = false;

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null)
			Conductor.songPosition = FlxG.sound.music.time;

		animTimer += elapsed;

		// Animate rings & floating particles
		if (ringOuter != null)
		{
			ringOuter.angle += 18 * elapsed;
			ringOuter.scale.x = FlxMath.lerp(ringOuter.scale.x, 1.0, Math.min(1, elapsed * 8));
			ringOuter.scale.y = ringOuter.scale.x;
		}
		if (ringInner != null)
		{
			ringInner.angle -= 28 * elapsed;
			ringInner.scale.x = FlxMath.lerp(ringInner.scale.x, 1.0, Math.min(1, elapsed * 8));
			ringInner.scale.y = ringInner.scale.x;
		}
		if (auraCyan != null)
			auraCyan.alpha = FlxMath.lerp(auraCyan.alpha, 0.12, Math.min(1, elapsed * 6));

		for (i in 0...particles.length)
		{
			particles[i].y -= particleSpeeds[i] * elapsed;
			particles[i].x += Math.sin(animTimer * 1.5 + i) * 14 * elapsed;
			if (particles[i].y < -20)
			{
				particles[i].y = FlxG.height + 15;
				particles[i].x = FlxG.random.float(40, FlxG.width - 40);
			}
		}

		var pressedEnter:Bool = FlxG.keys.justPressed.ENTER || controls.ACCEPT;

		if (skippedIntro && !transitioning && FlxG.mouse.justPressed && FlxG.mouse.overlaps(enterPillBg))
			pressedEnter = true;

		#if mobile
		for (touch in FlxG.touches.list)
		{
			if (touch.justPressed)
				pressedEnter = true;
		}
		#end

		var gamepad:FlxGamepad = FlxG.gamepads.lastActive;
		if (gamepad != null)
		{
			if (gamepad.justPressed.START)
				pressedEnter = true;
			#if switch
			if (gamepad.justPressed.B)
				pressedEnter = true;
			#end
		}

		if (initialized && !transitioning && skippedIntro)
		{
			if (!pressedEnter)
			{
				var pulse:Float = 0.5 + 0.5 * Math.sin(animTimer * 3.5);
				enterPillGlow.alpha = 0.2 + 0.35 * pulse;
				enterText.color = FlxColor.interpolate(0xFFFFFFFF, 0xFF00E5FF, pulse * 0.6);
				logoBl.y = 45 + Math.sin(animTimer * 2.0) * 6;
			}
			else
			{
				transitioning = true;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
				FlxG.camera.flash(ClientPrefs.data.flashing ? FlxColor.WHITE : 0x4CFFFFFF, 0.8);

				if (bfDance != null && bfDance.frames != null)
					bfDance.animation.play('hey', true);

				enterText.text = "LET'S GO!";
				enterText.color = 0xFFFFD166;
				FlxTween.tween(enterPillBg.scale, {x: 1.08, y: 1.08}, 0.25, {ease: FlxEase.backOut});
				FlxTween.tween(ringOuter.scale, {x: 1.35, y: 1.35}, 0.7, {ease: FlxEase.quadOut});
				FlxTween.tween(ringOuter, {alpha: 0}, 0.7);

				new FlxTimer().start(0.95, function(tmr:FlxTimer)
				{
					MusicBeatState.switchState(new MainMenuState());
					closedState = true;
				});
			}
		}

		if (initialized && pressedEnter && !skippedIntro)
		{
			skipIntro();
		}

		if(swagShader != null)
		{
			if(controls.UI_LEFT) swagShader.hue -= elapsed * 0.1;
			if(controls.UI_RIGHT) swagShader.hue += elapsed * 0.1;
		}

		super.update(elapsed);
	}

	function createCoolText(textArray:Array<String>, ?offset:Float = 0)
	{
		for (i in 0...textArray.length)
		{
			var money:Alphabet = new Alphabet(0, 0, textArray[i], true);
			money.screenCenter(X);
			money.y += (i * 60) + 200 + offset;
			if(credGroup != null && textGroup != null)
			{
				credGroup.add(money);
				textGroup.add(money);
			}
		}
	}

	function addMoreText(text:String, ?offset:Float = 0)
	{
		if(textGroup != null && credGroup != null) {
			var coolText:Alphabet = new Alphabet(0, 0, text, true);
			coolText.screenCenter(X);
			coolText.y += (textGroup.length * 60) + 200 + offset;
			credGroup.add(coolText);
			textGroup.add(coolText);
		}
	}

	function deleteCoolText()
	{
		while (textGroup.members.length > 0)
		{
			credGroup.remove(textGroup.members[0], true);
			textGroup.remove(textGroup.members[0], true);
		}
	}

	private var sickBeats:Int = 0;
	public static var closedState:Bool = false;
	override function beatHit()
	{
		super.beatHit();

		if(logoBl != null)
			logoBl.animation.play('bump', true);

		if(bfDance != null && bfDance.frames != null && !transitioning)
			bfDance.animation.play('idle', true);

		if(ringOuter != null && !transitioning)
			ringOuter.scale.set(1.06, 1.06);
		if(ringInner != null && !transitioning)
			ringInner.scale.set(1.08, 1.08);
		if(auraCyan != null)
			auraCyan.alpha = 0.22;

		if(!closedState)
		{
			sickBeats++;
			switch (sickBeats)
			{
				case 1:
					FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
					FlxG.sound.music.fadeIn(4, 0, 0.7);
				case 2:
					createCoolText(['Psych Engine by'], 40);
				case 4:
					addMoreText('Shadow Mario', 40);
					addMoreText('Riveren', 40);
				case 5:
					deleteCoolText();
				case 6:
					createCoolText(['Not associated', 'with'], -40);
				case 8:
					addMoreText('newgrounds', -40);
					ngSpr.visible = true;
				case 9:
					deleteCoolText();
					ngSpr.visible = false;
				case 10:
					createCoolText([curWacky[0]]);
				case 12:
					addMoreText(curWacky[1]);
				case 13:
					deleteCoolText();
				case 14:
					addMoreText('Friday');
				case 15:
					addMoreText('Night');
				case 16:
					addMoreText('Funkin');
				case 17:
					skipIntro();
			}
		}
	}

	var skippedIntro:Bool = false;
	function skipIntro():Void
	{
		if (!skippedIntro)
		{
			remove(ngSpr);
			remove(credGroup);
			FlxG.camera.flash(FlxColor.WHITE, 2.5);
			skippedIntro = true;
		}
	}
}
