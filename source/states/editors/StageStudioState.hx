package states.editors;

import backend.StageData;
import objects.Character;

import flixel.FlxCamera;
import flixel.FlxObject;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.util.FlxSpriteUtil;
import haxe.Json;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

typedef StageMotionKeyframe = {
	var t:Float;
	var x:Float;
	var y:Float;
	var scale:Float;
	var angle:Float;
	var alpha:Float;
}

typedef StagePropData = {
	var name:String;
	var image:String;
	var x:Float;
	var y:Float;
	var scale:Float;
	var angle:Float;
	var alpha:Float;
	var color:Int;
	var flipX:Bool;
	var flipY:Bool;
	var scroll:Float;
	var inFront:Bool;
	var beatBop:Bool;
	var visible:Bool;
	var keyframes:Array<StageMotionKeyframe>;
}

class StageStudioState extends MusicBeatState
{
	// Editor Palette
	static inline var COL_BG:Int       = 0xFF161922;
	static inline var COL_PANEL:Int    = 0xFF1E222E;
	static inline var COL_CARD:Int     = 0xFF282D3D;
	static inline var COL_BORDER:Int   = 0xFF384056;
	static inline var COL_CYAN:Int     = 0xFF00E5FF;
	static inline var COL_PURPLE:Int   = 0xFF5B2EFF;
	static inline var COL_PINK:Int     = 0xFFFF2AA8;
	static inline var COL_RED:Int      = 0xFFFF2A55;
	static inline var COL_YELLOW:Int   = 0xFFFFE600;
	static inline var COL_GREEN:Int    = 0xFF2AFF88;

	var camStage:FlxCamera;
	var camHUD:FlxCamera;
	var camFollow:FlxObject;

	// Stage objects
	var backLayer:FlxTypedGroup<FlxSprite>;
	var charLayer:FlxGroup;
	var frontLayer:FlxTypedGroup<FlxSprite>;

	var dadChar:Character;
	var bfChar:Character;
	var gfChar:Character;

	var propsData:Array<StagePropData> = [];
	var propSprites:Array<FlxSprite> = [];
	var selectedIdx:Int = -1;

	// Selection outline box (on camStage)
	var selBox:FlxSprite;

	// Dragging state
	var isDraggingProp:Bool = false;
	var dragOffsetX:Float = 0;
	var dragOffsetY:Float = 0;

	// Recording / Playback
	var isRecording:Bool = false;
	var isPlaying:Bool = false;
	var recTime:Float = 0;
	var recSampleTimer:Float = 0;
	var recDuration:Float = 0;

	// UI Elements (on camHUD)
	var stageName:String = "custom_stage";
	var stageNameBtnTxt:FlxText;
	var statusTxt:FlxText;
	var zoomTxt:FlxText;
	var propInfoTxt:FlxText;
	var recBtnBg:FlxSprite;
	var recBtnTxt:FlxText;
	var playBtnBg:FlxSprite;
	var playBtnTxt:FlxText;
	var timelineFill:FlxSprite;
	var timelineTxt:FlxText;
	var stageFrame:FlxSprite;
	var pulseTimer:Float = 0;

	// Left Layer List UI
	var layerRowBgs:Array<FlxSprite> = [];
	var layerRowTxts:Array<FlxText> = [];
	static inline var MAX_VISIBLE_LAYERS:Int = 8;
	var layerScroll:Int = 0;

	// Buttons (HUD)
	var btnMap:Array<{bg:FlxSprite, baseScale:Float, cb:Void->Void}> = [];

	// Image Browser Popup
	var browserGroup:FlxGroup;
	var browserOpen:Bool = false;
	var availableImages:Array<String> = [];
	var browserScroll:Int = 0;
	var browserRowBgs:Array<FlxSprite> = [];
	var browserRowTxts:Array<FlxText> = [];
	static inline var BROWSER_ROWS:Int = 10;

	// Color Swatches
	var colorSwatches:Array<Int> = [
		0xFFFFFFFF, // Normal
		0xFF9B4DFF, // Purple
		0xFFFF6A2A, // Fire Orange
		0xFF00E5FF, // Cyan
		0xFFFF2AA8, // Hot Pink
		0xFFFF2A55, // Red
		0xFFFFE600, // Yellow
		0xFF444A5E  // Dark Slate
	];

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		// 1. Setup Cameras (Stage Viewport + HUD)
		camStage = new FlxCamera(224, 52, 812, 540);
		camStage.bgColor = 0xFF0D0F14;
		camStage.zoom = 0.65;

		camHUD = new FlxCamera();
		camHUD.bgColor.alpha = 0;

		FlxG.cameras.reset(camStage);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.setDefaultDrawTarget(camHUD, true);

		camFollow = new FlxObject(640, 360, 1, 1);
		add(camFollow);
		camFollow.cameras = [camStage];
		camStage.follow(camFollow, LOCKON, 1);

		// 2. Stage Layers
		backLayer = new FlxTypedGroup<FlxSprite>();
		backLayer.cameras = [camStage];
		add(backLayer);

		charLayer = new FlxGroup();
		charLayer.cameras = [camStage];
		add(charLayer);

		frontLayer = new FlxTypedGroup<FlxSprite>();
		frontLayer.cameras = [camStage];
		add(frontLayer);

		// Spawn Reference Characters (Dad & BF)
		try
		{
			gfChar = new Character(400, 130, 'gf', false);
			gfChar.scrollFactor.set(0.95, 0.95);
			gfChar.cameras = [camStage];
			charLayer.add(gfChar);

			dadChar = new Character(100, 100, 'dad', false);
			dadChar.cameras = [camStage];
			charLayer.add(dadChar);

			bfChar = new Character(770, 450, 'bf', true);
			bfChar.cameras = [camStage];
			charLayer.add(bfChar);
		}
		catch (e:Dynamic)
		{
			trace('StageStudio: Character preview error: $e');
		}

		// Selection Outline Box
		selBox = new FlxSprite(0, 0).makeGraphic(100, 100, 0x00000000, true);
		FlxSpriteUtil.drawRect(selBox, 0, 0, 100, 100, 0x00000000, {thickness: 4, color: COL_CYAN});
		selBox.cameras = [camStage];
		selBox.visible = false;
		add(selBox);

		// Add default starter backdrop if available
		addStarterStage();

		// 3. Build Editor HUD
		buildHUD();
		scanAvailableImages();
		buildImageBrowser();
		refreshLayerList();
		refreshPropInfo();

		FlxG.mouse.visible = true;
		super.create();
	}

	function addStarterStage():Void
	{
		if (Paths.fileExists('images/stageback.png', IMAGE))
			addProp('stageback', 'stageback', -600, -200, 1.0, false);
		if (Paths.fileExists('images/stagefront.png', IMAGE))
			addProp('stagefront', 'stagefront', -650, 600, 1.1, false);
	}

	function addButton(x:Float, y:Float, w:Int, h:Int, label:String, bgCol:Int, txtCol:Int, cb:Void->Void, ?txtSize:Int = 15):FlxSprite
	{
		var bg = new FlxSprite(x, y).makeGraphic(w, h, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(bg, 0, 0, w, h, 10, 10, bgCol, {thickness: 1.5, color: 0x44FFFFFF});
		bg.cameras = [camHUD];
		add(bg);

		if (label != "")
		{
			var txt = new FlxText(x, y + (h - txtSize) * 0.5 - 1, w, label, txtSize);
			txt.setFormat(Paths.font("vcr.ttf"), txtSize, txtCol, CENTER);
			txt.cameras = [camHUD];
			add(txt);
		}

		btnMap.push({bg: bg, baseScale: 1.0, cb: cb});
		return bg;
	}

	function buildHUD():Void
	{
		// Sleek border around the Stage Viewport (drawn WHITE so .color tints cleanly!)
		stageFrame = new FlxSprite(222, 50).makeGraphic(816, 544, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(stageFrame, 0, 0, 816, 544, 12, 12, 0x00000000, {thickness: 3, color: FlxColor.WHITE});
		stageFrame.color = COL_BORDER;
		stageFrame.cameras = [camHUD];
		add(stageFrame);

		// Top Header Bar
		var topBar = new FlxSprite(0, 0).makeGraphic(FlxG.width, 50, COL_PANEL);
		topBar.cameras = [camHUD];
		add(topBar);

		var title = new FlxText(16, 12, 420, "STAGE STUDIO // BETA v1.0", 22);
		title.setFormat(Paths.font("vcr.ttf"), 22, COL_CYAN, LEFT);
		title.cameras = [camHUD];
		add(title);

		statusTxt = new FlxText(420, 15, 520, "READY - DRAG PROPS ON STAGE OR PRESS [REC]", 16);
		statusTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER);
		statusTxt.cameras = [camHUD];
		add(statusTxt);

		addButton(980, 9, 130, 32, "SAVE STAGE", COL_PURPLE, FlxColor.WHITE, saveStageFiles, 15);
		addButton(1122, 9, 140, 32, "EXIT [ESC]", COL_CARD, COL_RED, exitEditor, 15);

		// Left Sidebar: LAYERS
		var leftBg = new FlxSprite(0, 50).makeGraphic(222, 544, COL_PANEL);
		leftBg.cameras = [camHUD];
		add(leftBg);

		var leftHdr = new FlxText(12, 60, 198, "LAYERS", 18);
		leftHdr.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, LEFT);
		leftHdr.cameras = [camHUD];
		add(leftHdr);

		for (i in 0...MAX_VISIBLE_LAYERS)
		{
			var ry:Float = 92 + i * 44;
			var rBg = new FlxSprite(10, ry).makeGraphic(202, 38, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawRoundRect(rBg, 0, 0, 202, 38, 8, 8, FlxColor.WHITE, {thickness: 1, color: 0x33FFFFFF});
			rBg.color = COL_CARD;
			rBg.cameras = [camHUD];
			add(rBg);
			layerRowBgs.push(rBg);

			var rTxt = new FlxText(18, ry + 10, 186, "", 15);
			rTxt.setFormat(Paths.font("vcr.ttf"), 15, FlxColor.WHITE, LEFT);
			rTxt.cameras = [camHUD];
			add(rTxt);
			layerRowTxts.push(rTxt);
		}

		addButton(10, 460, 96, 34, "UP", COL_CARD, FlxColor.WHITE, function() moveLayer(-1));
		addButton(116, 460, 96, 34, "DOWN", COL_CARD, FlxColor.WHITE, function() moveLayer(1));
		addButton(10, 502, 96, 34, "FRONT/BACK", COL_CARD, COL_CYAN, toggleFrontBack, 13);
		addButton(116, 502, 96, 34, "DELETE", COL_CARD, COL_RED, deleteSelectedProp);
		addButton(10, 546, 202, 38, "+ ADD IMAGE", COL_PURPLE, FlxColor.WHITE, openImageBrowser, 16);

		// Right Sidebar: PROPERTIES
		var rightBg = new FlxSprite(1038, 50).makeGraphic(242, 544, COL_PANEL);
		rightBg.cameras = [camHUD];
		add(rightBg);

		var rightHdr = new FlxText(1050, 60, 218, "PROPERTIES", 18);
		rightHdr.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, LEFT);
		rightHdr.cameras = [camHUD];
		add(rightHdr);

		propInfoTxt = new FlxText(1050, 92, 218, "NO LAYER SELECTED", 15);
		propInfoTxt.setFormat(Paths.font("vcr.ttf"), 15, COL_CYAN, LEFT);
		propInfoTxt.cameras = [camHUD];
		add(propInfoTxt);

		// Scale & Angle & Alpha buttons
		addButton(1050, 214, 104, 32, "SCALE -", COL_CARD, FlxColor.WHITE, function() tweakProp(0, -0.1));
		addButton(1164, 214, 104, 32, "SCALE +", COL_CARD, FlxColor.WHITE, function() tweakProp(0, 0.1));

		addButton(1050, 254, 104, 32, "ANGLE -15", COL_CARD, FlxColor.WHITE, function() tweakProp(1, -15));
		addButton(1164, 254, 104, 32, "ANGLE +15", COL_CARD, FlxColor.WHITE, function() tweakProp(1, 15));

		addButton(1050, 294, 104, 32, "ALPHA -", COL_CARD, FlxColor.WHITE, function() tweakProp(2, -0.1));
		addButton(1164, 294, 104, 32, "ALPHA +", COL_CARD, FlxColor.WHITE, function() tweakProp(2, 0.1));

		addButton(1050, 336, 104, 32, "FLIP X", COL_CARD, COL_YELLOW, function() toggleFlag(0));
		addButton(1164, 336, 104, 32, "FLIP Y", COL_CARD, COL_YELLOW, function() toggleFlag(1));

		addButton(1050, 378, 218, 32, "TOGGLE BEAT BOP", COL_CARD, COL_GREEN, function() toggleFlag(2));
		addButton(1050, 418, 218, 32, "HIDE / SHOW LAYER", COL_CARD, FlxColor.WHITE, function() toggleFlag(3));

		var colorLbl = new FlxText(1050, 462, 218, "COLOR TINT", 15);
		colorLbl.setFormat(Paths.font("vcr.ttf"), 15, FlxColor.WHITE, LEFT);
		colorLbl.cameras = [camHUD];
		add(colorLbl);

		for (c in 0...colorSwatches.length)
		{
			var col:Int = c % 4;
			var row:Int = Math.floor(c / 4);
			var sx:Float = 1050 + col * 56;
			var sy:Float = 488 + row * 44;
			var swatchCol:Int = colorSwatches[c];
			addButton(sx, sy, 48, 36, "", swatchCol, FlxColor.WHITE, function() setPropColor(swatchCol));
		}

		// Viewport Zoom Pill (bottom-right of camStage)
		var zoomBg = new FlxSprite(856, 544).makeGraphic(170, 38, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(zoomBg, 0, 0, 170, 38, 10, 10, COL_PANEL, {thickness: 1.5, color: COL_BORDER});
		zoomBg.alpha = 0.92;
		zoomBg.cameras = [camHUD];
		add(zoomBg);

		zoomTxt = new FlxText(860, 554, 92, "ZOOM: 0.65", 14);
		zoomTxt.setFormat(Paths.font("vcr.ttf"), 14, FlxColor.WHITE, CENTER);
		zoomTxt.cameras = [camHUD];
		add(zoomTxt);

		addButton(956, 548, 30, 30, "+", COL_CARD, COL_CYAN, function() changeZoom(0.1));
		addButton(990, 548, 30, 30, "-", COL_CARD, COL_CYAN, function() changeZoom(-0.1));

		// Bottom Bar: MOTION RECORDER
		var botBg = new FlxSprite(0, 594).makeGraphic(FlxG.width, 126, COL_PANEL);
		botBg.cameras = [camHUD];
		add(botBg);

		var recHdr = new FlxText(16, 604, 300, "MOTION RECORDER (DRAG PROP WHILE RECORDING)", 15);
		recHdr.setFormat(Paths.font("vcr.ttf"), 15, COL_CYAN, LEFT);
		recHdr.cameras = [camHUD];
		add(recHdr);

		recBtnBg = new FlxSprite(18, 634).makeGraphic(110, 66, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(recBtnBg, 0, 0, 110, 66, 12, 12, COL_RED, {thickness: 1.5, color: 0x55FFFFFF});
		recBtnBg.cameras = [camHUD];
		add(recBtnBg);

		recBtnTxt = new FlxText(18, 654, 110, "● REC", 22);
		recBtnTxt.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE, CENTER);
		recBtnTxt.cameras = [camHUD];
		add(recBtnTxt);
		btnMap.push({bg: recBtnBg, baseScale: 1.0, cb: toggleRecord});

		playBtnBg = new FlxSprite(140, 634).makeGraphic(110, 66, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(playBtnBg, 0, 0, 110, 66, 12, 12, COL_CARD, {thickness: 1.5, color: 0x44FFFFFF});
		playBtnBg.cameras = [camHUD];
		add(playBtnBg);

		playBtnTxt = new FlxText(140, 654, 110, "▶ PLAY", 20);
		playBtnTxt.setFormat(Paths.font("vcr.ttf"), 20, COL_GREEN, CENTER);
		playBtnTxt.cameras = [camHUD];
		add(playBtnTxt);
		btnMap.push({bg: playBtnBg, baseScale: 1.0, cb: togglePlayback});

		addButton(262, 634, 110, 66, "CLEAR REC", COL_CARD, COL_YELLOW, clearRecording, 15);

		// Timeline Track
		var tlBg = new FlxSprite(390, 646).makeGraphic(630, 42, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(tlBg, 0, 0, 630, 42, 10, 10, COL_BG, {thickness: 1.5, color: COL_BORDER});
		tlBg.cameras = [camHUD];
		add(tlBg);

		timelineFill = new FlxSprite(390, 646).makeGraphic(630, 42, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(timelineFill, 0, 0, 630, 42, 10, 10, COL_PURPLE);
		timelineFill.origin.x = 0;
		timelineFill.scale.x = 0;
		timelineFill.cameras = [camHUD];
		add(timelineFill);

		timelineTxt = new FlxText(396, 657, 618, "KEYFRAMES: 0 | 0.00s", 16);
		timelineTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER);
		timelineTxt.cameras = [camHUD];
		add(timelineTxt);

		addButton(1040, 634, 224, 66, "", COL_CARD, COL_CYAN, cycleStageName, 15);
		stageNameBtnTxt = new FlxText(1040, 659, 224, "STAGE: " + stageName, 15);
		stageNameBtnTxt.setFormat(Paths.font("vcr.ttf"), 15, COL_CYAN, CENTER);
		stageNameBtnTxt.cameras = [camHUD];
		add(stageNameBtnTxt);
	}

	function scanAvailableImages():Void
	{
		availableImages = [];
		#if sys
		var roots:Array<String> = ['assets/shared/images', 'mods/images'];
		if (Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			roots.push('mods/' + Mods.currentModDirectory + '/images');

		for (root in roots)
		{
			scanDirRecursive(root, '');
		}
		#end
		if (availableImages.length == 0)
			availableImages = ['stageback', 'stagefront', 'stagecurtains'];
	}

	function scanDirRecursive(base:String, rel:String):Void
	{
		#if sys
		var path:String = (rel == '') ? base : (base + '/' + rel);
		if (!FileSystem.exists(path) || !FileSystem.isDirectory(path)) return;

		for (entry in FileSystem.readDirectory(path))
		{
			var full:String = path + '/' + entry;
			var subRel:String = (rel == '') ? entry : (rel + '/' + entry);
			if (FileSystem.isDirectory(full))
			{
				var low = entry.toLowerCase();
				if (low != 'characters' && low != 'icons' && low != 'pixelui')
					scanDirRecursive(base, subRel);
			}
			else if (StringTools.endsWith(entry.toLowerCase(), '.png'))
			{
				var imgKey:String = subRel.substr(0, subRel.length - 4);
				if (!availableImages.contains(imgKey))
					availableImages.push(imgKey);
			}
		}
		#end
	}

	function buildImageBrowser():Void
	{
		browserGroup = new FlxGroup();
		browserGroup.cameras = [camHUD];
		add(browserGroup);

		var dim = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, 0xBB000000);
		browserGroup.add(dim);

		var box = new FlxSprite(320, 80).makeGraphic(640, 560, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(box, 0, 0, 640, 560, 14, 14, COL_PANEL, {thickness: 2, color: COL_CYAN});
		browserGroup.add(box);

		var hdr = new FlxText(340, 96, 600, "PICK IMAGE FROM ASSETS / MODS (MOUSE WHEEL SCROLL)", 18);
		hdr.setFormat(Paths.font("vcr.ttf"), 18, COL_CYAN, CENTER);
		browserGroup.add(hdr);

		for (i in 0...BROWSER_ROWS)
		{
			var ry:Float = 136 + i * 42;
			var bg = new FlxSprite(344, ry).makeGraphic(592, 36, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawRoundRect(bg, 0, 0, 592, 36, 8, 8, COL_CARD);
			browserGroup.add(bg);
			browserRowBgs.push(bg);

			var txt = new FlxText(356, ry + 8, 568, "", 16);
			txt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT);
			browserGroup.add(txt);
			browserRowTxts.push(txt);
		}

		browserGroup.visible = false;
	}

	function openImageBrowser():Void
	{
		scanAvailableImages();
		browserScroll = 0;
		browserOpen = true;
		browserGroup.visible = true;
		refreshBrowserRows();
	}

	function refreshBrowserRows():Void
	{
		for (i in 0...BROWSER_ROWS)
		{
			var idx:Int = browserScroll + i;
			if (idx < availableImages.length)
			{
				browserRowBgs[i].visible = true;
				browserRowTxts[i].visible = true;
				browserRowTxts[i].text = availableImages[idx];
			}
			else
			{
				browserRowBgs[i].visible = false;
				browserRowTxts[i].visible = false;
			}
		}
	}

	function addProp(name:String, img:String, x:Float, y:Float, scroll:Float, inFront:Bool):Void
	{
		var cleanName:String = name + '_' + (propsData.length + 1);
		var data:StagePropData = {
			name: cleanName,
			image: img,
			x: x,
			y: y,
			scale: 1.0,
			angle: 0,
			alpha: 1.0,
			color: 0xFFFFFFFF,
			flipX: false,
			flipY: false,
			scroll: scroll,
			inFront: inFront,
			beatBop: false,
			visible: true,
			keyframes: []
		};

		var spr = new FlxSprite(x, y);
		try
		{
			spr.loadGraphic(Paths.image(img));
		}
		catch (e:Dynamic)
		{
			spr.makeGraphic(200, 200, COL_PURPLE);
		}
		spr.scrollFactor.set(scroll, scroll);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [camStage];

		if (inFront) frontLayer.add(spr);
		else backLayer.add(spr);

		propsData.push(data);
		propSprites.push(spr);
		selectedIdx = propsData.length - 1;

		refreshLayerList();
		refreshPropInfo();
	}

	function refreshLayerList():Void
	{
		if (selectedIdx >= propsData.length) selectedIdx = propsData.length - 1;
		for (i in 0...MAX_VISIBLE_LAYERS)
		{
			var idx:Int = layerScroll + i;
			if (idx < propsData.length)
			{
				var p = propsData[idx];
				layerRowBgs[i].visible = true;
				layerRowTxts[i].visible = true;
				layerRowBgs[i].color = (idx == selectedIdx) ? COL_PURPLE : COL_CARD;
				var tag:String = p.inFront ? "[F] " : "[B] ";
				if (!p.visible) tag = "[H] ";
				layerRowTxts[i].text = tag + p.name;
			}
			else
			{
				layerRowBgs[i].visible = false;
				layerRowTxts[i].visible = false;
			}
		}
	}

	function refreshPropInfo():Void
	{
		if (selectedIdx < 0 || selectedIdx >= propsData.length)
		{
			propInfoTxt.text = "NO LAYER SELECTED";
			selBox.visible = false;
			timelineTxt.text = "KEYFRAMES: 0 | 0.00s";
			timelineFill.scale.x = 0;
			return;
		}

		var p = propsData[selectedIdx];
		propInfoTxt.text = 'NAME: ${p.name}\nPOS: ${Std.int(p.x)}, ${Std.int(p.y)}\nSCALE: ${FlxMath.roundDecimal(p.scale, 2)}x\nANGLE: ${Std.int(p.angle)}\nALPHA: ${Std.int(p.alpha * 100)}%\nBOP: ${p.beatBop ? "ON" : "OFF"}';

		var spr = propSprites[selectedIdx];
		selBox.visible = true;
		selBox.setPosition(spr.x, spr.y);
		selBox.setGraphicSize(Std.int(Math.max(20, spr.width)), Std.int(Math.max(20, spr.height)));
		selBox.updateHitbox();

		timelineTxt.text = 'KEYFRAMES: ${p.keyframes.length} | ${FlxMath.roundDecimal(recDuration, 2)}s';
	}

	function syncSpriteToData(idx:Int):Void
	{
		var p = propsData[idx];
		var spr = propSprites[idx];
		spr.setPosition(p.x, p.y);
		spr.scale.set(p.scale, p.scale);
		spr.updateHitbox();
		spr.angle = p.angle;
		spr.alpha = p.alpha;
		spr.color = p.color;
		spr.flipX = p.flipX;
		spr.flipY = p.flipY;
		spr.visible = p.visible;
	}

	function moveLayer(dir:Int):Void
	{
		if (selectedIdx < 0 || propsData.length < 2) return;
		var target:Int = selectedIdx + dir;
		if (target < 0 || target >= propsData.length) return;

		var tmpD = propsData[selectedIdx];
		propsData[selectedIdx] = propsData[target];
		propsData[target] = tmpD;

		var tmpS = propSprites[selectedIdx];
		propSprites[selectedIdx] = propSprites[target];
		propSprites[target] = tmpS;

		backLayer.clear();
		frontLayer.clear();
		for (i in 0...propsData.length)
		{
			if (propsData[i].inFront) frontLayer.add(propSprites[i]);
			else backLayer.add(propSprites[i]);
		}

		selectedIdx = target;
		refreshLayerList();
	}

	function toggleFrontBack():Void
	{
		if (selectedIdx < 0) return;
		var p = propsData[selectedIdx];
		var spr = propSprites[selectedIdx];
		p.inFront = !p.inFront;
		if (p.inFront)
		{
			backLayer.remove(spr, true);
			frontLayer.add(spr);
		}
		else
		{
			frontLayer.remove(spr, true);
			backLayer.add(spr);
		}
		refreshLayerList();
	}

	function deleteSelectedProp():Void
	{
		if (selectedIdx < 0) return;
		var spr = propSprites[selectedIdx];
		backLayer.remove(spr, true);
		frontLayer.remove(spr, true);
		spr.destroy();
		propsData.splice(selectedIdx, 1);
		propSprites.splice(selectedIdx, 1);
		if (selectedIdx >= propsData.length) selectedIdx = propsData.length - 1;
		refreshLayerList();
		refreshPropInfo();
	}

	function tweakProp(type:Int, delta:Float):Void
	{
		if (selectedIdx < 0) return;
		var p = propsData[selectedIdx];
		if (type == 0) p.scale = FlxMath.bound(p.scale + delta, 0.1, 5.0);
		if (type == 1) p.angle = (p.angle + delta) % 360;
		if (type == 2) p.alpha = FlxMath.bound(p.alpha + delta, 0.05, 1.0);
		syncSpriteToData(selectedIdx);
		refreshPropInfo();
	}

	function toggleFlag(flag:Int):Void
	{
		if (selectedIdx < 0) return;
		var p = propsData[selectedIdx];
		if (flag == 0) p.flipX = !p.flipX;
		if (flag == 1) p.flipY = !p.flipY;
		if (flag == 2) p.beatBop = !p.beatBop;
		if (flag == 3) p.visible = !p.visible;
		syncSpriteToData(selectedIdx);
		refreshLayerList();
		refreshPropInfo();
	}

	function setPropColor(col:Int):Void
	{
		if (selectedIdx < 0) return;
		propsData[selectedIdx].color = col;
		syncSpriteToData(selectedIdx);
	}

	function changeZoom(delta:Float):Void
	{
		camStage.zoom = FlxMath.bound(camStage.zoom + delta, 0.25, 2.0);
		zoomTxt.text = 'ZOOM: ${FlxMath.roundDecimal(camStage.zoom, 2)}';
	}

	function toggleRecord():Void
	{
		if (selectedIdx < 0)
		{
			statusTxt.text = "SELECT A LAYER FIRST BEFORE RECORDING!";
			return;
		}
		isPlaying = false;
		isRecording = !isRecording;
		if (isRecording)
		{
			propsData[selectedIdx].keyframes = [];
			recTime = 0;
			recSampleTimer = 0;
			recDuration = 0;
			recBtnTxt.text = "■ STOP";
			statusTxt.text = "RECORDING... DRAG THE SELECTED PROP!";
		}
		else
		{
			recDuration = recTime;
			recBtnTxt.text = "● REC";
			statusTxt.text = 'RECORDED ${propsData[selectedIdx].keyframes.length} KEYFRAMES!';
			refreshPropInfo();
		}
	}

	function togglePlayback():Void
	{
		if (selectedIdx < 0 || propsData[selectedIdx].keyframes.length < 2)
		{
			statusTxt.text = "NO RECORDING ON THIS LAYER YET!";
			return;
		}
		isRecording = false;
		recBtnTxt.text = "● REC";
		isPlaying = !isPlaying;
		recTime = 0;
		playBtnTxt.text = isPlaying ? "■ STOP" : "▶ PLAY";
		statusTxt.text = isPlaying ? "PLAYING RECORDED MOTION..." : "STOPPED PLAYBACK";
	}

	function clearRecording():Void
	{
		if (selectedIdx < 0) return;
		isRecording = false;
		isPlaying = false;
		propsData[selectedIdx].keyframes = [];
		recDuration = 0;
		recBtnTxt.text = "● REC";
		playBtnTxt.text = "▶ PLAY";
		timelineFill.scale.x = 0;
		refreshPropInfo();
		statusTxt.text = "CLEARED RECORDING FOR SELECTED LAYER";
	}

	function cycleStageName():Void
	{
		var names = ["custom_stage", "burning_stage", "lab_stage", "purple_stage"];
		var idx = (names.indexOf(stageName) + 1) % names.length;
		stageName = names[idx];
		if (stageNameBtnTxt != null)
			stageNameBtnTxt.text = "STAGE: " + stageName;
		statusTxt.text = "STAGE NAME SET TO: " + stageName;
	}

	function saveStageFiles():Void
	{
		#if sys
		var stagesDir:String = 'mods/stages';
		if (!FileSystem.exists('mods')) FileSystem.createDirectory('mods');
		if (!FileSystem.exists(stagesDir)) FileSystem.createDirectory(stagesDir);

		var stageJson = {
			directory: "",
			defaultZoom: 0.9,
			isPixelStage: false,
			boyfriend: [770, 100],
			girlfriend: [400, 130],
			opponent: [100, 100],
			hide_girlfriend: false
		};
		File.saveContent('$stagesDir/$stageName.json', Json.stringify(stageJson, "\t"));

		var lua:String = '-- Auto-generated by Stage Studio Beta\n';
		lua += 'local motionTime = 0\n';
		lua += 'local beatProps = {}\n';
		lua += 'local animTracks = {}\n\n';
		lua += 'function onCreate()\n';

		for (p in propsData)
		{
			var n = p.name;
			lua += '\tmakeLuaSprite("$n", "${p.image}", ${p.x}, ${p.y})\n';
			lua += '\tsetScrollFactor("$n", ${p.scroll}, ${p.scroll})\n';
			lua += '\tscaleObject("$n", ${p.scale}, ${p.scale})\n';
			lua += '\tsetProperty("$n.angle", ${p.angle})\n';
			lua += '\tsetProperty("$n.alpha", ${p.alpha})\n';
			lua += '\tsetProperty("$n.flipX", ${p.flipX})\n';
			lua += '\tsetProperty("$n.flipY", ${p.flipY})\n';
			lua += '\tsetProperty("$n.visible", ${p.visible})\n';
			if (p.color != 0xFFFFFFFF)
			{
				var hex:String = StringTools.hex(p.color & 0xFFFFFF, 6);
				lua += '\tsetProperty("$n.color", getColorFromHex("$hex"))\n';
			}
			lua += '\taddLuaSprite("$n", ${p.inFront})\n';
			if (p.beatBop)
				lua += '\ttable.insert(beatProps, {name = "$n", baseScale = ${p.scale}})\n';

			if (p.keyframes.length >= 2)
			{
				lua += '\tanimTracks["$n"] = {\n';
				for (k in p.keyframes)
					lua += '\t\t{t = ${FlxMath.roundDecimal(k.t, 3)}, x = ${FlxMath.roundDecimal(k.x, 1)}, y = ${FlxMath.roundDecimal(k.y, 1)}, s = ${FlxMath.roundDecimal(k.scale, 2)}, a = ${FlxMath.roundDecimal(k.angle, 1)}, al = ${FlxMath.roundDecimal(k.alpha, 2)}},\n';
				lua += '\t}\n';
			}
		}

		lua += 'end\n\n';
		lua += 'function onBeatHit()\n';
		lua += '\tfor _, bp in ipairs(beatProps) do\n';
		lua += '\t\tscaleObject(bp.name, bp.baseScale * 1.06, bp.baseScale * 1.06)\n';
		lua += '\t\tdoTweenX(bp.name.."bx", bp.name..".scale", bp.baseScale, 0.25, "quadOut")\n';
		lua += '\t\tdoTweenY(bp.name.."by", bp.name..".scale", bp.baseScale, 0.25, "quadOut")\n';
		lua += '\tend\nend\n\n';

		lua += 'function onUpdate(elapsed)\n';
		lua += '\tmotionTime = motionTime + elapsed\n';
		lua += '\tfor name, frames in pairs(animTracks) do\n';
		lua += '\t\tlocal dur = frames[#frames].t\n';
		lua += '\t\tif dur > 0 then\n';
		lua += '\t\t\tlocal curT = motionTime % dur\n';
		lua += '\t\t\tfor i = 1, #frames - 1 do\n';
		lua += '\t\t\t\tlocal f1, f2 = frames[i], frames[i+1]\n';
		lua += '\t\t\t\tif curT >= f1.t and curT <= f2.t then\n';
		lua += '\t\t\t\t\tlocal r = (curT - f1.t) / math.max(0.001, (f2.t - f1.t))\n';
		lua += '\t\t\t\t\tsetProperty(name..".x", f1.x + (f2.x - f1.x) * r)\n';
		lua += '\t\t\t\t\tsetProperty(name..".y", f1.y + (f2.y - f1.y) * r)\n';
		lua += '\t\t\t\t\tsetProperty(name..".angle", f1.a + (f2.a - f1.a) * r)\n';
		lua += '\t\t\t\t\tsetProperty(name..".alpha", f1.al + (f2.al - f1.al) * r)\n';
		lua += '\t\t\t\t\tbreak\n';
		lua += '\t\t\t\tend\n';
		lua += '\t\t\tend\n';
		lua += '\t\tend\n';
		lua += '\tend\nend\n';

		File.saveContent('$stagesDir/$stageName.lua', lua);
		statusTxt.text = 'SAVED: mods/stages/$stageName.json + .lua !';
		#end
	}

	function exitEditor():Void
	{
		FlxG.sound.play(Paths.sound('cancelMenu'));
		MusicBeatState.switchState(new MasterEditorMenu());
	}

	function isOverHUD(spr:FlxSprite):Bool
	{
		if (spr == null || !spr.visible) return false;
		var mx:Float = FlxG.mouse.screenX;
		var my:Float = FlxG.mouse.screenY;
		return mx >= spr.x && mx <= spr.x + spr.width && my >= spr.y && my <= spr.y + spr.height;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		// Smooth Button Hover Feel
		for (b in btnMap)
		{
			var hovered = isOverHUD(b.bg);
			var targetScale = hovered ? 1.05 : 1.0;
			b.bg.scale.x = FlxMath.lerp(b.bg.scale.x, targetScale, elapsed * 14);
			b.bg.scale.y = FlxMath.lerp(b.bg.scale.y, targetScale, elapsed * 14);
			b.bg.alpha = hovered ? 1.0 : 0.9;
		}

		// Live Recording / Playback Frame Pulse
		pulseTimer += elapsed * 5;
		if (isRecording)
		{
			stageFrame.color = COL_RED;
			stageFrame.alpha = 0.6 + Math.sin(pulseTimer) * 0.4;
		}
		else if (isPlaying)
		{
			stageFrame.color = COL_GREEN;
			stageFrame.alpha = 0.7 + Math.sin(pulseTimer) * 0.3;
		}
		else
		{
			stageFrame.color = COL_BORDER;
			stageFrame.alpha = 1.0;
		}

		// Handle Image Browser popup
		if (browserOpen)
		{
			if (FlxG.mouse.wheel != 0)
			{
				browserScroll = Std.int(FlxMath.bound(browserScroll - FlxG.mouse.wheel, 0, Math.max(0, availableImages.length - BROWSER_ROWS)));
				refreshBrowserRows();
			}
			if (FlxG.keys.justPressed.ESCAPE || FlxG.mouse.justPressedRight)
			{
				browserOpen = false;
				browserGroup.visible = false;
				return;
			}
			if (FlxG.mouse.justPressed)
			{
				for (i in 0...BROWSER_ROWS)
				{
					if (browserRowBgs[i].visible && isOverHUD(browserRowBgs[i]))
					{
						var imgName = availableImages[browserScroll + i];
						addProp(imgName.split('/').pop(), imgName, 200, 150, 1.0, false);
						browserOpen = false;
						browserGroup.visible = false;
						return;
					}
				}
			}
			return;
		}

		if (FlxG.keys.justPressed.ESCAPE)
		{
			exitEditor();
			return;
		}

		// Camera Pan (WASD) & Zoom (Wheel)
		var panSpeed:Float = 550 * elapsed / camStage.zoom;
		if (FlxG.keys.pressed.W) camFollow.y -= panSpeed;
		if (FlxG.keys.pressed.S) camFollow.y += panSpeed;
		if (FlxG.keys.pressed.A) camFollow.x -= panSpeed;
		if (FlxG.keys.pressed.D) camFollow.x += panSpeed;

		if (FlxG.mouse.wheel != 0 && FlxG.mouse.x > 224 && FlxG.mouse.x < 1036 && FlxG.mouse.y > 50 && FlxG.mouse.y < 594)
		{
			changeZoom(FlxG.mouse.wheel * 0.08);
		}

		// HUD Button Clicks
		if (FlxG.mouse.justPressed)
		{
			for (b in btnMap)
			{
				if (isOverHUD(b.bg))
				{
					b.cb();
					return;
				}
			}

			for (i in 0...MAX_VISIBLE_LAYERS)
			{
				if (layerRowBgs[i].visible && isOverHUD(layerRowBgs[i]))
				{
					selectedIdx = layerScroll + i;
					refreshLayerList();
					refreshPropInfo();
					return;
				}
			}

			// Dragging selected prop inside Stage Viewport
			if (selectedIdx >= 0 && FlxG.mouse.x > 224 && FlxG.mouse.x < 1036 && FlxG.mouse.y > 50 && FlxG.mouse.y < 594)
			{
				var spr = propSprites[selectedIdx];
				var worldPos = FlxG.mouse.getWorldPosition(camStage);
				isDraggingProp = true;
				dragOffsetX = spr.x - worldPos.x;
				dragOffsetY = spr.y - worldPos.y;
			}
		}

		if (isDraggingProp)
		{
			if (FlxG.mouse.pressed)
			{
				var worldPos = FlxG.mouse.getWorldPosition(camStage);
				propsData[selectedIdx].x = worldPos.x + dragOffsetX;
				propsData[selectedIdx].y = worldPos.y + dragOffsetY;
				syncSpriteToData(selectedIdx);
				refreshPropInfo();
			}
			else
			{
				isDraggingProp = false;
			}
		}

		// Recording Motion Keyframes
		if (isRecording && selectedIdx >= 0)
		{
			recTime += elapsed;
			recSampleTimer += elapsed;
			if (recSampleTimer >= 0.08)
			{
				recSampleTimer = 0;
				var p = propsData[selectedIdx];
				p.keyframes.push({
					t: recTime,
					x: p.x,
					y: p.y,
					scale: p.scale,
					angle: p.angle,
					alpha: p.alpha
				});
				timelineTxt.text = 'REC... ${p.keyframes.length} FRAMES | ${FlxMath.roundDecimal(recTime, 2)}s';
			}
		}

		// Playback Motion Keyframes
		if (isPlaying && selectedIdx >= 0)
		{
			var p = propsData[selectedIdx];
			if (p.keyframes.length >= 2)
			{
				var dur = p.keyframes[p.keyframes.length - 1].t;
				if (dur > 0)
				{
					recTime = (recTime + elapsed) % dur;
					timelineFill.scale.x = recTime / dur;
					for (i in 0...p.keyframes.length - 1)
					{
						var f1 = p.keyframes[i];
						var f2 = p.keyframes[i + 1];
						if (recTime >= f1.t && recTime <= f2.t)
						{
							var r = (recTime - f1.t) / Math.max(0.001, f2.t - f1.t);
							p.x = FlxMath.lerp(f1.x, f2.x, r);
							p.y = FlxMath.lerp(f1.y, f2.y, r);
							p.angle = FlxMath.lerp(f1.angle, f2.angle, r);
							p.alpha = FlxMath.lerp(f1.alpha, f2.alpha, r);
							syncSpriteToData(selectedIdx);
							refreshPropInfo();
							break;
						}
					}
				}
			}
		}
	}
}
