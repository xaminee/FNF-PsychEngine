package objects;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import flixel.util.FlxSpriteUtil.LineStyle;

class SparkingHealthBar extends FlxSpriteGroup
{
	public static inline var SPARKING_DURATION:Float = 12.0;

	public var iconP1:HealthIcon;
	public var iconP2:HealthIcon;

	// Bar dimensions
	var totalWidth:Int = 596;
	var barWidth:Int = 250;
	var barHeight:Int = 16;
	var skewOffset:Int = 12;
	var centerGap:Int = 72;

	// Opponent (Left) Bar
	var p2Bg:FlxSprite;
	var p2Trail:FlxSprite;
	var p2Fill:FlxSprite;
	var p2KiSegs:Array<FlxSprite> = [];
	var p2SparkTxt:FlxText;

	// Player (Right) Bar
	var p1Bg:FlxSprite;
	var p1Trail:FlxSprite;
	var p1Fill:FlxSprite;
	var p1KiSegs:Array<FlxSprite> = [];
	var p1SparkTxt:FlxText;

	// Center Pizza-Clock Timer & Score Backdrop
	var clockBg:FlxSprite;
	var clockPie:FlxSprite;
	var clockPin:FlxSprite;
	var lastClockPct:Int = -1;
	public var scoreBg:FlxSprite;

	// State
	var curHealth:Float = 1.0;
	var p1TrailRatio:Float = 1.0;
	var p2TrailRatio:Float = 1.0;

	public var p1Ki:Float = 0.0; // 0.0 .. 4.0
	public var p2Ki:Float = 0.0; // 0.0 .. 4.0
	public var p1Sparking:Bool = false;
	public var p2Sparking:Bool = false;
	public var p1SparkTimer:Float = 0.0;
	public var p2SparkTimer:Float = 0.0;

	var pulseTime:Float = 0.0;

	public function new(x:Float, y:Float, p1Icon:HealthIcon, p2Icon:HealthIcon)
	{
		super(x, y);

		this.iconP1 = p1Icon;
		this.iconP2 = p2Icon;

		var fullW:Int = barWidth + skewOffset;
		var leftX:Float = 0;
		var rightX:Float = fullW + centerGap;

		// 1. Opponent (Left) Bar
		p2Bg = new FlxSprite(leftX - 3, -3).makeGraphic(fullW + 6, barHeight + 6, FlxColor.TRANSPARENT, true);
		drawSkewedRect(p2Bg, 3, 3, barWidth, barHeight, skewOffset, 0xCC0B0E17, {thickness: 2, color: 0xFF3A4466});
		add(p2Bg);

		p2Trail = new FlxSprite(leftX, 0).makeGraphic(fullW, barHeight, FlxColor.TRANSPARENT, true);
		drawSkewedRect(p2Trail, 0, 0, barWidth, barHeight, skewOffset, 0xFFFFE600);
		add(p2Trail);

		p2Fill = new FlxSprite(leftX, 0).makeGraphic(fullW, barHeight, FlxColor.TRANSPARENT, true);
		drawSkewedRect(p2Fill, 0, 0, barWidth, barHeight, skewOffset, FlxColor.WHITE);
		p2Fill.color = 0xFFB829FF;
		add(p2Fill);

		// 2. Player (Right) Bar
		p1Bg = new FlxSprite(rightX - 3, -3).makeGraphic(fullW + 6, barHeight + 6, FlxColor.TRANSPARENT, true);
		drawSkewedRect(p1Bg, 3, 3, barWidth, barHeight, skewOffset, 0xCC0B0E17, {thickness: 2, color: 0xFF3A4466});
		add(p1Bg);

		p1Trail = new FlxSprite(rightX, 0).makeGraphic(fullW, barHeight, FlxColor.TRANSPARENT, true);
		drawSkewedRect(p1Trail, 0, 0, barWidth, barHeight, skewOffset, 0xFFFFE600);
		add(p1Trail);

		p1Fill = new FlxSprite(rightX, 0).makeGraphic(fullW, barHeight, FlxColor.TRANSPARENT, true);
		drawSkewedRect(p1Fill, 0, 0, barWidth, barHeight, skewOffset, FlxColor.WHITE);
		p1Fill.color = 0xFF00E5FF;
		add(p1Fill);

		// 3. Center Decorated Pizza-Slice Clock (drawn once for bezel, pie redrawn only on 1% change)
		var clockX:Float = fullW + (centerGap - 56) * 0.5;
		var clockY:Float = (barHeight - 56) * 0.5;

		clockBg = new FlxSprite(clockX, clockY).makeGraphic(56, 56, FlxColor.TRANSPARENT, true);
		// Outer metallic bezel & inner face
		FlxSpriteUtil.drawCircle(clockBg, 28, 28, 26, 0xFF141826, {thickness: 2.5, color: 0xFF4F5D85});
		FlxSpriteUtil.drawCircle(clockBg, 28, 28, 21, 0xFF0B0E17, {thickness: 1.0, color: 0xFF283048});
		// 8 decorative clock tick marks around the dial
		for (t in 0...8)
		{
			var ang:Float = t * (Math.PI / 4);
			var rIn:Float = (t % 2 == 0) ? 19.5 : 21.0;
			var rOut:Float = 24.0;
			FlxSpriteUtil.drawLine(
				clockBg,
				28 + Math.cos(ang) * rIn, 28 + Math.sin(ang) * rIn,
				28 + Math.cos(ang) * rOut, 28 + Math.sin(ang) * rOut,
				{thickness: (t % 2 == 0) ? 2.0 : 1.2, color: (t % 2 == 0) ? 0xFF00E5FF : 0xFF7D8BB0}
			);
		}
		add(clockBg);

		clockPie = new FlxSprite(clockX, clockY).makeGraphic(56, 56, FlxColor.TRANSPARENT, true);
		add(clockPie);

		clockPin = new FlxSprite(clockX, clockY).makeGraphic(56, 56, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(clockPin, 28, 28, 3.5, 0xFFFFFFFF, {thickness: 1, color: 0xFF0B0E17});
		add(clockPin);

		redrawClockPie(1.0);

		// 4. 4 Ki Segments Under Opponent Bar (Left -> Right)
		var segW:Int = 54;
		var segH:Int = 8;
		var segGap:Int = 6;
		for (i in 0...4)
		{
			var sx:Float = leftX + 6 + i * (segW + segGap);
			var seg = new FlxSprite(sx, barHeight + 7).makeGraphic(segW + 10, segH + 4, FlxColor.TRANSPARENT, true);
			drawSkewedRect(seg, 2, 2, segW, segH, 6, FlxColor.WHITE, {thickness: 1, color: 0x88FFFFFF});
			seg.color = 0xFFB829FF;
			seg.alpha = 0.22;
			add(seg);
			p2KiSegs.push(seg);
		}

		// 5. 4 Ki Segments Under Player Bar (Right -> Left)
		for (i in 0...4)
		{
			var sx:Float = rightX + 6 + i * (segW + segGap);
			var seg = new FlxSprite(sx, barHeight + 7).makeGraphic(segW + 10, segH + 4, FlxColor.TRANSPARENT, true);
			drawSkewedRect(seg, 2, 2, segW, segH, 6, FlxColor.WHITE, {thickness: 1, color: 0x88FFFFFF});
			seg.color = 0xFF00E5FF;
			seg.alpha = 0.22;
			add(seg);
			p1KiSegs.push(seg);
		}

		// 6. Sparking Mode Labels
		p2SparkTxt = new FlxText(leftX, -20, fullW, "SPARKING!", 14);
		p2SparkTxt.setFormat(Paths.font("vcr.ttf"), 14, 0xFFFFD700, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		p2SparkTxt.visible = false;
		add(p2SparkTxt);

		p1SparkTxt = new FlxText(rightX, -20, fullW, "SPARKING!", 14);
		p1SparkTxt.setFormat(Paths.font("vcr.ttf"), 14, 0xFFFFD700, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		p1SparkTxt.visible = false;
		add(p1SparkTxt);

		// 7. Wide Styled Score Bar Backdrop Underneath
		var scoreW:Int = 660;
		scoreBg = new FlxSprite((totalWidth - scoreW) * 0.5, barHeight + 24).makeGraphic(scoreW + 16, 28, FlxColor.TRANSPARENT, true);
		drawSkewedRect(scoreBg, 2, 2, scoreW, 24, 10, 0xC40E121E, {thickness: 1.5, color: 0xFF3A4466});
		add(scoreBg);
	}

	function drawSkewedRect(spr:FlxSprite, ox:Float, oy:Float, w:Float, h:Float, skew:Float, fill:FlxColor, ?line:LineStyle):Void
	{
		var pts:Array<FlxPoint> = [
			FlxPoint.get(ox + skew, oy),
			FlxPoint.get(ox + w + skew, oy),
			FlxPoint.get(ox + w, oy + h),
			FlxPoint.get(ox, oy + h)
		];
		FlxSpriteUtil.drawPolygon(spr, pts, fill, line);
		for (p in pts) p.put();
	}

	function redrawClockPie(remaining:Float):Void
	{
		var pct:Int = Std.int(Math.round(remaining * 100));
		if (pct == lastClockPct) return;
		lastClockPct = pct;

		clockPie.pixels.fillRect(clockPie.pixels.rect, FlxColor.TRANSPARENT);

		if (remaining > 0.01)
		{
			var cx:Float = 28;
			var cy:Float = 28;
			var r:Float = 18.0;
			var steps:Int = Std.int(Math.max(3, Math.ceil(32 * remaining)));
			var startAngle:Float = -Math.PI * 0.5;
			var sweep:Float = remaining * Math.PI * 2.0;

			var pts:Array<FlxPoint> = [FlxPoint.get(cx, cy)];
			for (i in 0...steps + 1)
			{
				var a:Float = startAngle + (i / steps) * sweep;
				pts.push(FlxPoint.get(cx + Math.cos(a) * r, cy + Math.sin(a) * r));
			}
			FlxSpriteUtil.drawPolygon(clockPie, pts, FlxColor.WHITE);
			for (p in pts) p.put();
		}
		clockPie.dirty = true;

		// Green -> Yellow -> Orange -> Red as time runs out
		if (remaining > 0.65)
			clockPie.color = 0xFF2AFF88;
		else if (remaining > 0.35)
			clockPie.color = 0xFFFFE600;
		else if (remaining > 0.15)
			clockPie.color = 0xFFFF7A22;
		else
			clockPie.color = 0xFFFF2A55;
	}

	public function addPlayerKi(amount:Float):Void
	{
		if (p1Sparking) return;
		p1Ki = Math.min(4.0, p1Ki + amount);
		if (p1Ki >= 4.0)
		{
			p1Sparking = true;
			p1SparkTimer = SPARKING_DURATION;
		}
	}

	public function addOpponentKi(amount:Float):Void
	{
		if (p2Sparking) return;
		p2Ki = Math.min(4.0, p2Ki + amount);
		if (p2Ki >= 4.0)
		{
			p2Sparking = true;
			p2SparkTimer = SPARKING_DURATION;
		}
	}

	public function updateBar(health:Float, combo:Int, elapsed:Float, songPercent:Float = 0.0):Void
	{
		pulseTime += elapsed;
		curHealth = FlxMath.bound(health, 0, 2);

		// Update Pizza-Slice Clock (remaining = 1.0 -> 0.0)
		redrawClockPie(FlxMath.bound(1.0 - songPercent, 0.0, 1.0));

		// Fighting-game independent bars: both start 100% full at health = 1.0!
		var bfRatio:Float = FlxMath.bound(curHealth, 0.0, 1.0);
		var dadRatio:Float = FlxMath.bound(2.0 - curHealth, 0.0, 1.0);

		p1TrailRatio = FlxMath.lerp(p1TrailRatio, bfRatio, elapsed * 4.5);
		p2TrailRatio = FlxMath.lerp(p2TrailRatio, dadRatio, elapsed * 4.5);

		var fullW:Float = barWidth + skewOffset;

		// Opponent bar drains from left edge inward toward center
		p2Fill.clipRect = new FlxRect(fullW * (1.0 - dadRatio), 0, fullW * dadRatio, barHeight);
		p2Trail.clipRect = new FlxRect(fullW * (1.0 - p2TrailRatio), 0, fullW * p2TrailRatio, barHeight);

		// Player bar drains from right edge inward toward center
		p1Fill.clipRect = new FlxRect(0, 0, fullW * bfRatio, barHeight);
		p1Trail.clipRect = new FlxRect(0, 0, fullW * p1TrailRatio, barHeight);

		// Health color gradients (Gold when Sparking!)
		if (p1Sparking)
			p1Fill.color = 0xFFFFD700;
		else if (bfRatio < 0.25)
			p1Fill.color = 0xFFFF2A55;
		else if (bfRatio < 0.55)
			p1Fill.color = 0xFFFFE600;
		else
			p1Fill.color = 0xFF00E5FF;

		if (p2Sparking)
			p2Fill.color = 0xFFFFD700;
		else if (dadRatio < 0.25)
			p2Fill.color = 0xFFFF2A55;
		else if (dadRatio < 0.55)
			p2Fill.color = 0xFFFF8822;
		else
			p2Fill.color = 0xFFB829FF;

		// Update Player Sparking Timer & 4 Ki Segments (Right -> Left)
		if (p1Sparking)
		{
			p1SparkTimer -= elapsed;
			p1SparkTxt.visible = true;
			p1SparkTxt.alpha = 0.7 + 0.3 * Math.sin(pulseTime * 10);
			var remRatio:Float = Math.max(0, p1SparkTimer / SPARKING_DURATION) * 4.0;
			updateKiRow(p1KiSegs, remRatio, 0xFFFFD700, true);
			if (p1SparkTimer <= 0)
			{
				p1Sparking = false;
				p1Ki = 0.0;
				p1SparkTxt.visible = false;
			}
		}
		else
		{
			p1SparkTxt.visible = false;
			updateKiRow(p1KiSegs, p1Ki, 0xFF00E5FF, true);
		}

		// Update Opponent Sparking Timer & 4 Ki Segments (Left -> Right)
		if (p2Sparking)
		{
			p2SparkTimer -= elapsed;
			p2SparkTxt.visible = true;
			p2SparkTxt.alpha = 0.7 + 0.3 * Math.sin(pulseTime * 10);
			var remRatio:Float = Math.max(0, p2SparkTimer / SPARKING_DURATION) * 4.0;
			updateKiRow(p2KiSegs, remRatio, 0xFFFFD700, false);
			if (p2SparkTimer <= 0)
			{
				p2Sparking = false;
				p2Ki = 0.0;
				p2SparkTxt.visible = false;
			}
		}
		else
		{
			p2SparkTxt.visible = false;
			updateKiRow(p2KiSegs, p2Ki, 0xFFB829FF, false);
		}

		// Position Balanced Icons Symmetrically at Outer Ends of Both Bars
		if (iconP2 != null)
		{
			iconP2.x = this.x - iconP2.width - 6;
			iconP2.y = this.y + (barHeight * 0.5) - (iconP2.height * 0.5);
		}
		if (iconP1 != null)
		{
			iconP1.x = this.x + totalWidth + 6;
			iconP1.y = this.y + (barHeight * 0.5) - (iconP1.height * 0.5);
		}
	}

	function updateKiRow(segs:Array<FlxSprite>, value:Float, col:FlxColor, reverse:Bool):Void
	{
		for (i in 0...segs.length)
		{
			var segIdx:Int = reverse ? (segs.length - 1 - i) : i;
			var seg = segs[segIdx];
			seg.color = col;
			var fill:Float = FlxMath.bound(value - i, 0.0, 1.0);
			seg.alpha = (fill >= 0.99) ? 1.0 : (0.20 + fill * 0.55);
		}
	}
}
