package backend;

import haxe.Json;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

typedef PlayableCharData = {
	var id:String;
	var name:String;
	var character:String;
	var icon:String;
	var color:Int;
	var folder:String;
	var hideBaseWeeks:Bool;
	var songSuffix:String;
}

class PlayableChar
{
	public static var currentId:String = 'bf';
	public static var currentFolder:String = '';
	public static var currentData:PlayableCharData = getDefaultBF();

	public static var list:Array<PlayableCharData> = [];

	public static function getDefaultBF():PlayableCharData
	{
		return {
			id: 'bf',
			name: 'BOYFRIEND',
			character: 'bf',
			icon: 'bf',
			color: 0xFF00F0FF,
			folder: '',
			hideBaseWeeks: false,
			songSuffix: ''
		};
	}

	public static function reload():Array<PlayableCharData>
	{
		list = [getDefaultBF()];

		#if (MODS_ALLOWED && sys)
		var modsPath:String = Paths.mods();
		if (FileSystem.exists(modsPath) && FileSystem.isDirectory(modsPath))
		{
			var dirs:Array<String> = FileSystem.readDirectory(modsPath);
			dirs.sort(function(a, b) return Reflect.compare(a.toLowerCase(), b.toLowerCase()));

			for (dir in dirs)
			{
				var fullDir:String = modsPath + dir;
				if (!FileSystem.isDirectory(fullDir)) continue;

				var lower:String = dir.toLowerCase();
				if (StringTools.startsWith(lower, 'playablecharacter-'))
				{
					var charId:String = dir.substr('playablecharacter-'.length);
					if (charId.length == 0) continue;

					var data:PlayableCharData = {
						id: charId.toLowerCase(),
						name: charId.toUpperCase(),
						character: charId.toLowerCase(),
						icon: charId.toLowerCase(),
						color: 0xFF44FF66,
						folder: dir,
						hideBaseWeeks: true,
						songSuffix: '-' + charId.toLowerCase()
					};

					var jsonPath:String = fullDir + '/char.json';
					if (FileSystem.exists(jsonPath))
					{
						try
						{
							var raw:Dynamic = Json.parse(File.getContent(jsonPath));
							if (raw.name != null) data.name = Std.string(raw.name);
							if (raw.character != null) data.character = Std.string(raw.character);
							if (raw.icon != null) data.icon = Std.string(raw.icon);
							if (raw.hideBaseWeeks != null) data.hideBaseWeeks = (raw.hideBaseWeeks == true);
							if (raw.songSuffix != null) data.songSuffix = Std.string(raw.songSuffix);
							if (raw.color != null)
							{
								var colStr:String = Std.string(raw.color);
								var parsed = FlxColor.fromString(colStr);
								if (parsed != null) data.color = parsed;
							}
						}
						catch (e:Dynamic)
						{
							trace('PlayableChar: Error parsing $jsonPath: $e');
						}
					}
					list.push(data);
				}
			}
		}
		#end

		var found:Bool = false;
		for (c in list)
		{
			if (c.id == currentId)
			{
				currentData = c;
				currentFolder = c.folder;
				found = true;
				break;
			}
		}
		if (!found)
		{
			currentId = 'bf';
			currentFolder = '';
			currentData = list[0];
		}

		return list;
	}

	public static function select(data:PlayableCharData):Void
	{
		if (data == null) data = getDefaultBF();
		currentId = data.id;
		currentFolder = data.folder;
		currentData = data;
	}

	public static function isWeekAllowed(weekFolder:String, ?weekFileName:String = ''):Bool
	{
		if (weekFolder == null) weekFolder = '';
		if (weekFileName == null) weekFileName = '';

		var lowerFolder:String = weekFolder.toLowerCase();
		var lowerFile:String = weekFileName.toLowerCase();

		// Hide Weekend 1 (Pico week: Darnell, Lit Up, 2Hot, Blazin') from BF unless switched to Pico
		if (lowerFile == 'weekend1')
		{
			return (currentId == 'pico' || currentId == 'pico-playable');
		}

		// Any playablecharacter-* mod folder is locked unless it is the currently switched character
		if (lowerFolder.indexOf('playablecharacter-') != -1)
		{
			return (currentFolder.length > 0 && lowerFolder.indexOf(currentFolder.toLowerCase()) != -1 && currentId != 'bf');
		}

		// If switched to a custom character with hideBaseWeeks = true, hide normal/BF weeks
		if (currentId != 'bf' && currentData != null && currentData.hideBaseWeeks)
		{
			return false;
		}

		return true;
	}
}
