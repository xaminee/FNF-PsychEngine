package states;

import backend.WeekData;
import backend.Highscore;

import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxGridOverlay;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxSpriteUtil;

import haxe.Json;
import openfl.Assets;

typedef TitleData = {
	var titlex:Float;
	var titley:Float;
	var startx:Float;
	var starty:Float;
	var gfx:Float;
	var gfy:Float;
	var backgroundSprite:String;
	var bpm:Float;
}

class TitleState extends MusicBeatState
{
	public static var muteKeys:Array<FlxKey> = [FlxKey.ZERO];
	public static var volumeDownKeys:Array<FlxKey> = [FlxKey.NUMPADMINUS, FlxKey.MINUS];
	public static var volumeUpKeys:Array<FlxKey> = [FlxKey.NUMPADPLUS, FlxKey.PLUS];

	public static var initialized:Bool = false;
	public static var closedState:Bool = false;
	public static var updateVersion:String = '';

	// Arcade Palette
	static inline var COL_BG_1:Int     = 0xFF12081F;
	static inline var COL_BG_2:Int     = 0xFF1A0D2E;
	static inline var COL_PURPLE:Int   = 0xFF5B2EFF;
	static inline var COL_PINK:Int     = 0xFFFF2AA8;
	static inline var COL_CYAN:Int     = 0xFF00F0FF;
	static inline var COL_YELLOW:Int   = 0xFFFFE600;
	static inline var COL_DARK:Int     = 0xFF160B28;

	var checkerBg:FlxBackdrop;
	var logoBl:FlxSprite;
	var gfDance:FlxSprite;
	var danceLeft:Bool = false;

	var startShadow:FlxSprite;
	var startBg:FlxSprite;
	var startTxt:FlxText;

	var titleJSON:TitleData;
	var transitioning:Bool = false;
	var skippedIntro:Bool = false;
	var sickBeats:Int = 0;

	var introGroup:FlxSpriteGroup;
	var introText:FlxText;

	override public function create():Void
	{
		Paths.clearStoredMemory();
		super.create();

		if (!initialized)
		{
			FlxG.save.bind('funkin', CoolUtil.getSavePath());
			ClientPrefs.loadPrefs();
			Language.reloadPhrases();
			Highscore.load();
			if (FlxG.save.data != null && FlxG.save.data.weekCompleted != null)
				StoryMenuState.weekCompleted = FlxG.save.data.weekCompleted;
			if (FlxG.save.data != null && FlxG.save.data.fullscreen)
				FlxG.fullscreen = FlxG.save.data.fullscreen;
			persistentUpdate = true;
			persistentDraw = true;
		}

		// Load title JSON for BPM
		titleJSON = {
			titlex: -150,
			titley: -100,
			startx: 100,
			starty: 576,
			gfx: 512,
			gfy: 40,
			backgroundSprite: "",
			bpm: 102
		};

		var jsonPath:String = Paths.getSharedPath('images/gfDanceTitle.json');
		if (Assets.exists(jsonPath))
		{
			try
			{
				var parsed:TitleData = Json.parse(Assets.getText(jsonPath));
				if (parsed != null) titleJSON = parsed;
			}
			catch (e:Dynamic)
			{
				trace('TitleState: Error parsing gfDanceTitle.json: $e');
			}
		}

		startIntro();
	}

	function startIntro():Void
	{
		if (!initialized)
		{
			if (FlxG.sound.music == null)
			{
				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
				FlxG.sound.music.fadeIn(3, 0, 0.7);
			}
		}

		Conductor.bpm = (titleJSON != null && titleJSON.bpm > 0) ? titleJSON.bpm : 102;
		persistentUpdate = true;

		var aa:Bool = ClientPrefs.data.antialiasing;

		// 1. Arcade Checkerboard Background
		var bgSolid = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, COL_BG_1);
		add(bgSolid);

		checkerBg = new FlxBackdrop(FlxGridOverlay.createGrid(64, 64, 128, 128, true, COL_BG_2, 0x0));
		checkerBg.velocity.set(24, 24);
		checkerBg.antialiasing = aa;
		add(checkerBg);

		// Corner Concentric Rings
		var ringTop = new FlxSprite(500, -95).makeGraphic(220, 220, 0x00000000);
		FlxSpriteUtil.drawCircle(ringTop, 110, 110, 100, 0x00000000, {thickness: 16, color: FlxColor.WHITE});
		FlxSpriteUtil.drawCircle(ringTop, 110, 110, 65, 0x00000000, {thickness: 14, color: COL_PINK});
		ringTop.antialiasing = aa;
		add(ringTop);

		var ringBot = new FlxSprite(-85, FlxG.height - 140).makeGraphic(220, 220, 0x00000000);
		FlxSpriteUtil.drawCircle(ringBot, 110, 110, 100, 0x00000000, {thickness: 16, color: FlxColor.WHITE});
		FlxSpriteUtil.drawCircle(ringBot, 110, 110, 65, 0x00000000, {thickness: 14, color: COL_PINK});
		ringBot.antialiasing = aa;
		add(ringBot);

		// 2. Right Tilted Character Panel
		var rightShadow = new FlxSprite(748, -40).makeGraphic(580, 820, FlxColor.WHITE);
		rightShadow.color = COL_PURPLE;
		rightShadow.angle = -5.5;
		rightShadow.antialiasing = aa;
		add(rightShadow);

		var rightBg = new FlxSprite(764, -40).makeGraphic(580, 820, FlxColor.WHITE);
		rightBg.color = COL_PINK;
		rightBg.angle = -5.5;
		rightBg.antialiasing = aa;
		add(rightBg);

		gfDance = new FlxSprite(720, 90);
		gfDance.frames = Paths.getSparrowAtlas('gfDanceTitle');
		gfDance.animation.addByIndices('danceLeft', 'gfDance', [30, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], "", 24, false);
		gfDance.animation.addByIndices('danceRight', 'gfDance', [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29], "", 24, false);
		gfDance.scale.set(0.86, 0.86);
		gfDance.updateHitbox();
		gfDance.setPosition(760 + (480 - gfDance.width) * 0.5, 630 - gfDance.height);
		gfDance.antialiasing = aa;
		add(gfDance);

		// 3. Left FNF Logo
		logoBl = new FlxSprite(34, 46);
		logoBl.frames = Paths.getSparrowAtlas('logoBumpin');
		logoBl.animation.addByPrefix('bump', 'logo bumpin', 24, false);
		logoBl.animation.play('bump');
		logoBl.scale.set(0.84, 0.84);
		logoBl.updateHitbox();
		logoBl.antialiasing = aa;
		add(logoBl);

		// 4. Tilted "PRESS ENTER TO START" Arcade Pill
		startShadow = new FlxSprite(72, 540).makeGraphic(540, 74, FlxColor.WHITE);
		startShadow.color = COL_PINK;
		startShadow.angle = -2.0;
		startShadow.antialiasing = aa;
		add(startShadow);

		startBg = new FlxSprite(64, 532).makeGraphic(540, 74, FlxColor.WHITE);
		startBg.color = COL_PURPLE;
		startBg.angle = -2.0;
		startBg.antialiasing = aa;
		add(startBg);

		startTxt = new FlxText(64, 550, 540, "PRESS ENTER TO START", 30);
		startTxt.setFormat(Paths.font("vcr.ttf"), 30, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		startTxt.borderSize = 3;
		startTxt.angle = -2.0;
		startTxt.antialiasing = aa;
		add(startTxt);

		// 5. Brief Arcade Intro Overlay (skipped cleanly on ENTER or beat 6)
		introGroup = new FlxSpriteGroup();
		add(introGroup);

		var introBg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, COL_BG_1);
		introGroup.add(introBg);

		introText = new FlxText(60, 0, FlxG.width - 120, "PSYCH ENGINE\nARCADE EDITION", 44);
		introText.setFormat(Paths.font("vcr.ttf"), 44, COL_CYAN, CENTER, FlxTextBorderStyle.OUTLINE, COL_DARK);
		introText.borderSize = 3;
		introText.screenCenter(Y);
		introText.antialiasing = aa;
		introGroup.add(introText);

		if (initialized)
			skipIntro();
		else
			initialized = true;

		FlxG.mouse.visible = true;
	}

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null)
			Conductor.songPosition = FlxG.sound.music.time;

		FlxG.camera.zoom = FlxMath.lerp(1, FlxG.camera.zoom, Math.exp(-elapsed * 10));

		var pressedEnter:Bool = FlxG.keys.justPressed.ENTER || controls.ACCEPT || FlxG.mouse.justPressed;

		if (initialized && !transitioning && skippedIntro)
		{
			if (startBg != null)
			{
				var overStart:Bool = FlxG.mouse.overlaps(startBg);
				startBg.color = overStart ? COL_PINK : COL_PURPLE;
				startShadow.color = overStart ? COL_YELLOW : COL_PINK;
			}

			if (pressedEnter)
			{
				transitioning = true;
				FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
				FlxG.camera.flash(FlxColor.WHITE, 0.5);

				if (startBg != null)
				{
					startBg.color = COL_YELLOW;
					FlxTween.tween(startBg, {alpha: 0.4}, 0.1, {type: FlxTweenType.PINGPONG});
				}

				new FlxTimer().start(0.75, function(_)
				{
					closedState = true;
					MusicBeatState.switchState(new MainMenuState());
				});
			}
		}
		else if (initialized && !skippedIntro && pressedEnter)
		{
			skipIntro();
		}

		super.update(elapsed);
	}

	override function beatHit()
	{
		super.beatHit();

		FlxG.camera.zoom = 1.02;

		if (logoBl != null)
			logoBl.animation.play('bump', true);

		if (gfDance != null)
		{
			danceLeft = !danceLeft;
			gfDance.animation.play(danceLeft ? 'danceRight' : 'danceLeft');
		}

		if (!skippedIntro)
		{
			sickBeats++;
			switch (sickBeats)
			{
				case 1:
					if (introText != null) introText.text = "PSYCH ENGINE 1.0.4";
				case 3:
					if (introText != null) introText.text = "ARCADE EDITION";
				case 5:
					if (introText != null) introText.text = "FRIDAY NIGHT FUNKIN'";
				case 6:
					skipIntro();
			}
		}
	}

	function skipIntro():Void
	{
		if (!skippedIntro)
		{
			skippedIntro = true;
			if (introGroup != null)
			{
				FlxTween.tween(introGroup, {alpha: 0}, 0.3, {
					onComplete: function(_) {
						if (introGroup != null) introGroup.visible = false;
					}
				});
			}
			FlxG.camera.flash(FlxColor.WHITE, 0.6);
		}
	}
}
