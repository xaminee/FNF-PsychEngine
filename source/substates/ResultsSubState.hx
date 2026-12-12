package substates;

import flixel.util.FlxSpriteUtil;

class ResultsSubState extends MusicBeatSubstate
{
	var onContinueCallback:Void->Void;

	var bgOverlay:FlxSprite;
	var leftPanel:FlxSprite;
	var rightPanel:FlxSprite;

	var elimBanner:FlxSprite;
	var elimTxt:FlxText;

	var charDad:FlxSprite;
	var charBF:FlxSprite;

	var scoreTxt:FlxText;
	var accTxt:FlxText;
	var rankTxt:FlxText;
	var rankStamped:Bool = false;

	var targetScore:Int = 0;
	var targetAcc:Float = 0;
	var displayScore:Float = 0;
	var displayAcc:Float = 0;

	var judgeBars:Array<FlxSprite> = [];
	var judgeTargets:Array<Float> = [];

	var continueBtn:FlxSprite;
	var retryBtn:FlxSprite;

	var animTimer:Float = 0;
	var canInput:Bool = false;
	var bfColor:FlxColor = 0xFF00E5FF;
	var dadColor:FlxColor = 0xFFFF4D8D;

	public function new(onContinue:Void->Void)
	{
		super();
		this.onContinueCallback = onContinue;
	}

	override function create()
	{
		super.create();
		FlxG.mouse.visible = true;

		bfColor = getCharColor(PlayState.instance.boyfriend, 0xFF00E5FF);
		dadColor = getCharColor(PlayState.instance.dad, 0xFFFF4D8D);

		targetScore = PlayState.instance.songScore;
		targetAcc = Math.round(PlayState.instance.ratingPercent * 10000) / 100;
		var missesVal:Int = PlayState.instance.songMisses;

		var sicksVal:Int = getPlayInt('sicks');
		var goodsVal:Int = getPlayInt('goods');
		var badsVal:Int = getPlayInt('bads');
		var shitsVal:Int = getPlayInt('shits');
		var totalNotes:Int = Std.int(Math.max(1, sicksVal + goodsVal + badsVal + shitsVal + missesVal));

		// 1. Deep atmospheric backdrop
		bgOverlay = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF050812);
		bgOverlay.alpha = 0;
		bgOverlay.scrollFactor.set();
		add(bgOverlay);
		FlxTween.tween(bgOverlay, {alpha: 0.94}, 0.35, {ease: FlxEase.quadOut});

		// Diagonal background accent stripes
		var diag1:FlxSprite = new FlxSprite(480, -140).makeGraphic(260, 1000, bfColor);
		diag1.angle = 12;
		diag1.alpha = 0.08;
		diag1.scrollFactor.set();
		add(diag1);

		// Top Header Ribbon
		var headerBar:FlxSprite = new FlxSprite(0, -90).makeGraphic(FlxG.width, 86, 0xFF0B1020);
		headerBar.scrollFactor.set();
		add(headerBar);
		FlxTween.tween(headerBar, {y: 0}, 0.4, {ease: FlxEase.quartOut});

		var headerLine:FlxSprite = new FlxSprite(0, 84).makeGraphic(FlxG.width, 3, bfColor);
		headerLine.alpha = 0;
		headerLine.scrollFactor.set();
		add(headerLine);
		FlxTween.tween(headerLine, {alpha: 0.9}, 0.5, {startDelay: 0.2});

		var titleTxt:FlxText = new FlxText(42, 16, 400, "RESULTS", 40);
		titleTxt.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		titleTxt.scrollFactor.set();
		add(titleTxt);

		var songSub:FlxText = new FlxText(42, 58, 700, PlayState.SONG.song.toUpperCase() + "  [" + Difficulty.getString().toUpperCase() + "]", 16);
		songSub.setFormat(Paths.font("vcr.ttf"), 16, bfColor, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		songSub.scrollFactor.set();
		add(songSub);

		// 2. LEFT CARD: Opponent (ELIMINATED)
		leftPanel = new FlxSprite(-500, 108).makeGraphic(430, 500, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(leftPanel, 0, 0, 430, 500, 24, 24, 0xFF0E0B14, {thickness: 2, color: 0xFF472536});
		leftPanel.alpha = 0.92;
		leftPanel.scrollFactor.set();
		add(leftPanel);
		FlxTween.tween(leftPanel, {x: 42}, 0.45, {ease: FlxEase.quartOut, startDelay: 0.1});

		charDad = createCharPreview(PlayState.instance.dad, -400, 185, 0.56, false);
		if (charDad != null)
		{
			charDad.color = 0xFF6B7280;
			charDad.alpha = 0.78;
			FlxTween.tween(charDad, {x: 115}, 0.5, {ease: FlxEase.quartOut, startDelay: 0.15});
		}

		// Angled ELIMINATED slash banner
		elimBanner = new FlxSprite(48, 305).makeGraphic(418, 54, 0xFF881337);
		elimBanner.angle = -7;
		elimBanner.scale.set(0, 1);
		elimBanner.scrollFactor.set();
		add(elimBanner);
		FlxTween.tween(elimBanner.scale, {x: 1}, 0.35, {ease: FlxEase.backOut, startDelay: 0.45});

		elimTxt = new FlxText(48, 315, 418, "ELIMINATED", 32);
		elimTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		elimTxt.angle = -7;
		elimTxt.alpha = 0;
		elimTxt.scrollFactor.set();
		add(elimTxt);
		FlxTween.tween(elimTxt, {alpha: 1}, 0.25, {startDelay: 0.55});

		var oppLabel:FlxText = new FlxText(62, 545, 390, PlayState.SONG.player2.toUpperCase(), 22);
		oppLabel.setFormat(Paths.font("vcr.ttf"), 22, 0xFF94A3B8, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		oppLabel.scrollFactor.set();
		add(oppLabel);

		// 3. RIGHT CARD: Player Stats, Judgement Bars, Rank Stamp & Winner BF
		rightPanel = new FlxSprite(1300, 108).makeGraphic(746, 500, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(rightPanel, 0, 0, 746, 500, 24, 24, 0xFF0C1224, {thickness: 2, color: bfColor});
		rightPanel.alpha = 0.94;
		rightPanel.scrollFactor.set();
		add(rightPanel);
		FlxTween.tween(rightPanel, {x: 492}, 0.45, {ease: FlxEase.quartOut, startDelay: 0.1});

		var winRibbon:FlxSprite = new FlxSprite(520, 128).makeGraphic(160, 32, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(winRibbon, 0, 0, 160, 32, 14, 14, 0xFF064E3B, {thickness: 2, color: 0xFF00FF9D});
		winRibbon.scrollFactor.set();
		add(winRibbon);

		var winTxt:FlxText = new FlxText(520, 134, 160, "WINNER", 18);
		winTxt.setFormat(Paths.font("vcr.ttf"), 18, 0xFF00FF9D, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		winTxt.scrollFactor.set();
		add(winTxt);

		scoreTxt = new FlxText(520, 174, 420, "SCORE: 0", 36);
		scoreTxt.setFormat(Paths.font("vcr.ttf"), 36, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreTxt.scrollFactor.set();
		add(scoreTxt);

		accTxt = new FlxText(520, 220, 420, "ACCURACY: 0.00%", 24);
		accTxt.setFormat(Paths.font("vcr.ttf"), 24, bfColor, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		accTxt.scrollFactor.set();
		add(accTxt);

		// Judgement Breakdown Bars
		var jNames:Array<String> = ["SICK", "GOOD", "BAD", "SHIT", "MISS"];
		var jVals:Array<Int> = [sicksVal, goodsVal, badsVal, shitsVal, missesVal];
		var jCols:Array<FlxColor> = [0xFF00E5FF, 0xFF00FF9D, 0xFFFFD166, 0xFFFF8C42, 0xFFFF4D6D];

		for (i in 0...jNames.length)
		{
			var jy:Float = 278 + (i * 58);

			var jLabel:FlxText = new FlxText(520, jy, 140, jNames[i] + ": " + jVals[i], 19);
			jLabel.setFormat(Paths.font("vcr.ttf"), 19, jCols[i], LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			jLabel.scrollFactor.set();
			add(jLabel);

			var barTrack:FlxSprite = new FlxSprite(520, jy + 26).makeGraphic(360, 12, 0xFF1A223B);
			barTrack.scrollFactor.set();
			add(barTrack);

			var barFill:FlxSprite = new FlxSprite(520, jy + 26).makeGraphic(360, 12, jCols[i]);
			barFill.origin.set(0, 6);
			barFill.scale.x = 0;
			barFill.scrollFactor.set();
			add(barFill);

			judgeBars.push(barFill);
			judgeTargets.push(jVals[i] / totalNotes);
		}

		// Winner BF Character on the right
		charBF = createCharPreview(PlayState.instance.boyfriend, 1320, 235, 0.62, true);
		if (charBF != null)
		{
			FlxTween.tween(charBF, {x: 920}, 0.55, {ease: FlxEase.quartOut, startDelay: 0.2});
		}

		// Big Rank Stamp (slams in after count-up)
		var rankStr:String = getRank(targetAcc, missesVal);
		var rankColor:FlxColor = getRankColor(rankStr);

		var rankTitle:FlxText = new FlxText(950, 126, 260, "RANK", 18);
		rankTitle.setFormat(Paths.font("vcr.ttf"), 18, 0xFF94A3B8, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		rankTitle.scrollFactor.set();
		add(rankTitle);

		rankTxt = new FlxText(950, 148, 260, rankStr, 86);
		rankTxt.setFormat(Paths.font("vcr.ttf"), 86, rankColor, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		rankTxt.scale.set(3.2, 3.2);
		rankTxt.alpha = 0;
		rankTxt.scrollFactor.set();
		add(rankTxt);

		// Bottom Action Buttons
		continueBtn = new FlxSprite(360, 634).makeGraphic(260, 54, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(continueBtn, 0, 0, 260, 54, 24, 24, 0xFF0E2036, {thickness: 2, color: bfColor});
		continueBtn.scrollFactor.set();
		add(continueBtn);

		var contTxt:FlxText = new FlxText(360, 648, 260, "[ENTER] CONTINUE", 20);
		contTxt.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		contTxt.scrollFactor.set();
		add(contTxt);

		retryBtn = new FlxSprite(660, 634).makeGraphic(260, 54, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(retryBtn, 0, 0, 260, 54, 24, 24, 0xFF1D162B, {thickness: 2, color: 0xFFFFD166});
		retryBtn.scrollFactor.set();
		add(retryBtn);

		var retTxt:FlxText = new FlxText(660, 648, 260, "[R] RETRY", 20);
		retTxt.setFormat(Paths.font("vcr.ttf"), 20, 0xFFFFD166, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		retTxt.scrollFactor.set();
		add(retTxt);

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.5);

		new FlxTimer().start(0.55, function(tmr:FlxTimer)
		{
			canInput = true;
		});
	}

	function getPlayInt(field:String):Int
	{
		try
		{
			var v:Dynamic = Reflect.getProperty(PlayState.instance, field);
			if (v != null) return Std.int(v);
		}
		catch(e:Dynamic) {}
		return 0;
	}

	function getRank(acc:Float, misses:Int):String
	{
		if (misses == 0 && acc >= 98) return "S+";
		if (acc >= 93) return "S";
		if (acc >= 85) return "A";
		if (acc >= 75) return "B";
		if (acc >= 60) return "C";
		return "D";
	}

	function getRankColor(rank:String):FlxColor
	{
		switch(rank)
		{
			case "S+": return 0xFFFFD166;
			case "S": return 0xFF00E5FF;
			case "A": return 0xFF00FF9D;
			case "B": return 0xFFB366FF;
			case "C": return 0xFFFF8C42;
			default: return 0xFFFF4D6D;
		}
	}

	function getCharColor(char:Dynamic, fallback:FlxColor):FlxColor
	{
		try
		{
			if (char != null && char.healthColorArray != null && char.healthColorArray.length >= 3)
				return FlxColor.fromRGB(char.healthColorArray[0], char.healthColorArray[1], char.healthColorArray[2]);
		}
		catch(e:Dynamic) {}
		return fallback;
	}

	function createCharPreview(char:Dynamic, x:Float, y:Float, scaleVal:Float, preferHey:Bool):FlxSprite
	{
		try
		{
			if (char == null || char.imageFile == null) return null;
			var spr:FlxSprite = new FlxSprite(x, y);
			spr.frames = Paths.getSparrowAtlas(char.imageFile);
			if (spr.frames == null) return null;

			var chosenPrefix:String = null;
			var chosenFps:Int = 24;
			var anims:Array<Dynamic> = char.animationsArray;
			if (anims != null)
			{
				for (a in anims)
				{
					if (preferHey && a.anim == 'hey')
					{
						chosenPrefix = a.name;
						chosenFps = (a.fps != null) ? a.fps : 24;
						break;
					}
					if (a.anim == 'idle' || a.anim == 'danceLeft')
					{
						chosenPrefix = a.name;
						chosenFps = (a.fps != null) ? a.fps : 24;
					}
				}
			}
			if (chosenPrefix != null)
			{
				spr.animation.addByPrefix('pose', chosenPrefix, chosenFps, true);
				spr.animation.play('pose');
			}
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.scale.set(scaleVal, scaleVal);
			spr.updateHitbox();
			spr.scrollFactor.set();
			add(spr);
			return spr;
		}
		catch(e:Dynamic) {}
		return null;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		animTimer += elapsed;

		// Count-up animation for Score, Accuracy & Judgement Bars
		var progress:Float = Math.min(1.0, Math.max(0.0, (animTimer - 0.35) / 0.95));
		var eased:Float = 1 - Math.pow(1 - progress, 3);

		displayScore = targetScore * eased;
		displayAcc = targetAcc * eased;
		scoreTxt.text = "SCORE: " + Std.int(Math.round(displayScore));
		accTxt.text = "ACCURACY: " + (Math.round(displayAcc * 100) / 100) + "%";

		for (i in 0...judgeBars.length)
			judgeBars[i].scale.x = judgeTargets[i] * eased;

		// Slam Rank Stamp when tally completes
		if (!rankStamped && animTimer >= 1.25)
		{
			rankStamped = true;
			FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
			FlxTween.tween(rankTxt, {alpha: 1}, 0.12);
			FlxTween.tween(rankTxt.scale, {x: 1, y: 1}, 0.32, {ease: FlxEase.backOut});
		}

		if (!canInput) return;

		var clickContinue:Bool = (FlxG.mouse.justPressed && FlxG.mouse.overlaps(continueBtn, cameras[0]));
		var clickRetry:Bool = (FlxG.mouse.justPressed && FlxG.mouse.overlaps(retryBtn, cameras[0]));

		if (controls.ACCEPT || controls.BACK || clickContinue)
		{
			canInput = false;
			FlxG.mouse.visible = false;
			FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
			close();
			if (onContinueCallback != null) onContinueCallback();
		}
		else if (FlxG.keys.justPressed.R || clickRetry)
		{
			canInput = false;
			FlxG.mouse.visible = false;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			PauseSubState.restartSong(true);
		}
	}
}
