/*
The MIT License (MIT)

Copyright (c) 2016 Seth Duda

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files
(the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge,
publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE 
FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION 
WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

Variables explanations:
Aur_advancedRappellingItemsNeeded: 	Items needed for rappelling
	0: No items needed
	1: Only rope items needed (valid ropes are defined via AUR_rappellingRopes)
	2: Ropes and harness needed

AUR_advancedRappellingRopesHandling: 	What will happen with the rope after rappelling, and unit has detached from the rope, or has climbed up
	0: Rope is despawned, and rope/ropes are always kept in inventory
	1: Rope is despawned, and rope/ropes are left as a rope pile at point where unit started rappelling from
	2: Rope is persistent, and will be left hanging
	
AUR_advancedRappellingNewAction:		Action type for rappel action
	false: conventional action type, available only when the action menu is called via mouse scroll wheel
	true: New action type, available once all checks are passed, pops up in the middle of the screen
*/

if (!isServer) exitWith {};

AUR_Advanced_Urban_Rappelling_Install = {
	if (!isNil "AUR_RAPPELLING_INIT") exitWith {};																								// Prevent advanced urban rappelling from installing twice
	AUR_RAPPELLING_INIT = true;
	
	diag_log "Advanced Urban Rappelling Loading...";
	
	AUR_Has_Addon_Animations_Installed = {
		(count getText (configFile / "CfgMovesBasic" / "ManActions" / "AUR_01")) > 0;
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Has_EM_Animations_Installed = {
		(count getText (configFile / "CfgMovesBasic" / "ManActions" / "babe_em_jump_pst")) > 0;
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Has_Addon_Sounds_Installed = {
		private _config = getArray (configFile / "CfgSounds" / "AUR_Rappel_Start" / "sound");
		private _configMission = getArray (missionConfigFile / "CfgSounds" / "AUR_Rappel_Start" / "sound");
		(count _config > 0 || count _configMission > 0);
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Play_Rappelling_Sounds_Global = {
		_this remoteExec ["AUR_Play_Rappelling_Sounds", 0];
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Play_Rappelling_Sounds = {
		params ["_player", "_rappelDevice", "_rappelAncor"];
		if (!hasInterface || !(call AUR_Has_Addon_Sounds_Installed)) exitWith {};
		if (player distance _player < 15) then {
			[_player, "AUR_Rappel_Start"] call AUR_Play_3D_Sound;
			[_rappelDevice, "AUR_Rappel_Loop"] call AUR_Play_3D_Sound;
		};
		_this spawn {
			params ["_player", "_rappelDevice", "_rappelAncor"];
			private _lastDistanceFromAnchor = _rappelDevice distance _rappelAncor;
			private ["_distanceFromAnchor"];
			while {_player getVariable ["AUR_isRappelling", false]} do {
				_distanceFromAnchor = _rappelDevice distance _rappelAncor;
				if (_distanceFromAnchor > _lastDistanceFromAnchor + 0.1 && player distance _player < 15) then {
					[_player, "AUR_Rappel_Loop"] call AUR_Play_3D_Sound;
					sleep 0.2;
					[_rappelDevice, "AUR_Rappel_Loop"] call AUR_Play_3D_Sound;
				};
				sleep 0.9;
				_lastDistanceFromAnchor = _distanceFromAnchor;
			};
		};
		_this spawn {
			params ["_player"];
			while {_player getVariable ["AUR_isRappelling", false]} do {
				sleep 0.1;
			};
			if (player distance _player < 15) then {
				[_player, "AUR_Rappel_End"] call AUR_Play_3D_Sound;
			};
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Play_3D_Sound = {
		params ["_soundSource", "_className"];
		private _config = getArray (configFile / "CfgSounds" / _className / "sound");
		if (count _config > 0) exitWith {
			_soundSource say3D _className;
		};
		private _configMission = getArray (missionConfigFile / "CfgSounds" / _className / "sound");
		if (count _configMission > 0) exitWith {
			_soundSource say3D _className;
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Find_Nearby_Rappel_Point = {
		/*
			Description:
			Finds the nearest rappel point within 1.5m of the specified player.
			
			Parameter(s):
			_this #0: OBJECT - The rappelling unit
			_this #1: STRING - Search type - "FAST_EXISTS_CHECK" or "POSITION". If FAST_EXISTS_CHECK, this function
				does a quicker search for rappel points and return 1 if a possible rappel point is found, otherwise 0.
				If POSITION, the function will return the rappel position and direction in an array, or empty array if
				no position is found.
				
			Returns: 
			Number or Array (see above)
		*/
		params ["_unit", ["_searchType", "FAST_EXISTS_CHECK"]];
		private _unitPosition = getPosASL _unit;
		private _intersectionRadius = 1.5;
		private _intersectionDistance = 4;
		private _intersectionTests = 40;
		if (_searchType == "FAST_EXISTS_CHECK") then {_intersectionTests = 8};
		private _lastIntersectStartASL = [];
		private _lastIntersectionIntersected = false;
		private _edges = [];
		private _edge = [];
		private _fastExistsEdgeFound = false;		
		private ["_Xcoord", "_Ycoord", "_directionUnitVector", "_intersectStartASL", "_intersectEndASL", "_surfaces"];
		for "_i" from 0 to _intersectionTests do {																							// Search for nearby edges
			_Xcoord = cos ((360 / _intersectionTests) * _i);
			_Ycoord = sin ((360 / _intersectionTests) * _i);
			_directionUnitVector = vectorNormalized [_Xcoord, _Ycoord, 0];
			_intersectStartASL = _unitPosition vectorAdd (_directionUnitVector vectorMultiply _intersectionRadius) vectorAdd [0, 0, 1.5];
			_intersectEndASL = _intersectStartASL vectorAdd [0, 0, -5];
			_surfaces = lineIntersectsSurfaces [_intersectStartASL, _intersectEndASL, _unit, objNull, true, 1];
			if (_searchType == "FAST_EXISTS_CHECK") then {
				if (count _surfaces == 0) exitWith {_fastExistsEdgeFound = true};
			} else {
				if (count _surfaces > 0) then {
					if (!_lastIntersectionIntersected && _i != 0) then {
						// Moved from edge to no edge (edge end)
						_edge pushBack _lastIntersectStartASL;
						_edges pushBack _edge;
					};
					_lastIntersectionIntersected = true;
				} else {
					if (_lastIntersectionIntersected && _i != 0) then {
						// Moved from no edge to edge (edge start)
						_edge = [_intersectStartASL];
						if (_i == _intersectionTests) then {
							_edges pushBack _edge;
						};
					};
					_lastIntersectionIntersected = false;
				};
				_lastIntersectStartASL = _intersectStartASL;
			};
		};
		
		if (_searchType == "FAST_EXISTS_CHECK") exitWith {_fastExistsEdgeFound};
		
		private ["_firstEdge", "_edgeDistance"];
		if (count _edge == 1) then {																										// If edges found, return nearest edge
			_firstEdge = _edges deleteAt 0;
			_edges deleteAt (count _edges - 1);
			_edges pushBack (_edge + _firstEdge);
		};
		
		private _largestEdgeDistance = 0;
		private _largestEdge = [];
		{
			_edgeDistance = (_x select 0) distance (_x select 1);
			if (_edgeDistance > _largestEdgeDistance) then {
				_largestEdgeDistance = _edgeDistance;
				_largestEdge = _x;
			};
		} forEach _edges;
		
		if (count _largestEdge > 0) then {
			private _edgeStart = (_largestEdge select 0);
			_edgeStart set [2, getPosASL _unit select 2];
			private _edgeEnd = (_largestEdge select 1);
			_edgeEnd set [2, getPosASL _unit select 2];
			private _edgeMiddle = _edgeStart vectorAdd ((_edgeEnd vectorDiff _edgeStart) vectorMultiply 0.5);
			private _edgeDirection = vectorNormalized ((_edgeStart vectorFromTo _edgeEnd) vectorCrossProduct [0, 0, 1]);
			
			// Check to see if there's a surface we can attach the rope to (so it doesn't hang in the air)
			_unitPositionASL = getPosASL _unit;
			private _intersectStartASL = _unitPositionASL vectorAdd ((_unitPositionASL vectorFromTo _edgeStart) vectorMultiply (_intersectionRadius));
			_intersectEndASL = _intersectStartASL vectorAdd ((_intersectStartASL vectorFromTo _unitPositionASL) vectorMultiply (_intersectionRadius * 2)) vectorAdd [0, 0, -0.5];
			_surfaces = lineIntersectsSurfaces [_intersectStartASL, _intersectEndASL, _unit, objNull, true, 1, "FIRE", "NONE"];
			if (count _surfaces > 0) then {
				_edgeStart = (_surfaces select 0) select 0;
			};
			
			_intersectStartASL = _unitPositionASL vectorAdd ((_unitPositionASL vectorFromTo _edgeEnd) vectorMultiply (_intersectionRadius));
			_intersectEndASL = _intersectStartASL vectorAdd ((_intersectStartASL vectorFromTo _unitPositionASL) vectorMultiply (_intersectionRadius * 2)) vectorAdd [0, 0, -0.5];
			_surfaces = lineIntersectsSurfaces [_intersectStartASL, _intersectEndASL, _unit, objNull, true, 1, "FIRE", "NONE"];
			if (count _surfaces > 0) then {
				_edgeEnd = (_surfaces select 0) select 0;
			};
			
			_intersectStartASL = _unitPositionASL vectorAdd ((_unitPositionASL vectorFromTo _edgeMiddle) vectorMultiply (_intersectionRadius));
			_intersectEndASL = _intersectStartASL vectorAdd ((_intersectStartASL vectorFromTo _unitPositionASL) vectorMultiply (_intersectionRadius * 2)) vectorAdd [0, 0, -0.5];
			_surfaces = lineIntersectsSurfaces [_intersectStartASL, _intersectEndASL, _unit, objNull, true, 1, "FIRE", "NONE"];
			if (count _surfaces > 0) then {
				_edgeMiddle = (_surfaces select 0) select 0;
			};
			
			// Check to make sure there's an opening for rappelling (to stop people from rappelling through a wall)
			_intersectStartASL = _unitPosition vectorAdd [0, 0, 1.5];
			_intersectEndASL = _intersectStartASL vectorAdd (_edgeDirection vectorMultiply 4);
			_surfaces = lineIntersectsSurfaces [_intersectStartASL, _intersectEndASL, _unit, objNull, true, 1, "FIRE", "NONE"];
			if (count _surfaces > 0) exitWith {[]};
		
			[_edgeMiddle, _edgeDirection, [_edgeStart, _edgeEnd, _edgeMiddle]];
		} else {
			[];
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Rappel_Action_Check = {				// Check, if a unit has 'rappel action' available
		params ["_unit"];
		if (Aur_advancedRappellingItemsNeeded == 1 && !([_unit] call AUR_Rappel_Rope_Check)) exitWith {false};
		if (Aur_advancedRappellingItemsNeeded == 2 && (!("AUR_Rappel_Gear" in (items _unit)) || !([_unit] call AUR_Rappel_Rope_Check))) exitWith {false};
		if (_unit getVariable ["AUR_isRappelling", false]) exitWith {false};
		if (vehicle _unit != _unit) exitWith {false};
		if (([_unit] call AUR_Get_Unit_Height_Above_Ground) < AUR_minimalRappelHeight) exitWith {false};
		if !([_unit, "FAST_EXISTS_CHECK"] call AUR_Find_Nearby_Rappel_Point) exitWith {false};
		if (count ([_unit, "POSITION"] call AUR_Find_Nearby_Rappel_Point) == 0) exitWith {false};
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Rappel_Action_Check) _this: ", _this, ", _unit: ", _unit];
		true
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Rappel_Action = {
		params ["_player"];	
		private _rappelPoint = [_player, "POSITION"] call AUR_Find_Nearby_Rappel_Point;
		if (count _rappelPoint > 0) then {
			_player setVariable ["AUR_rappellingLastStartedTime", diag_tickTime];
			_player setVariable ["AUR_rappellingLastRappelPoint", _rappelPoint];				
			private _ropeLength = [_player, 100] call AUR_Get_Needed_Ropelength;																// get needed rope legth
			if (Aur_advancedRappellingItemsNeeded != 0) then {
				_ropeLength = [_player, _rappelPoint #0, _rappelPoint #1] call AUR_Get_Inventory_Ropelength;						// try to get needed length with ropes from player's inventory 					
			};
			[_player, _rappelPoint #0, _rappelPoint #1, _ropeLength] call AUR_Rappel;
		} else {
			[[localize "STR_COULD_NOT_ATTACH_ROPE", false], "AUR_Hint", _player] call AUR_RemoteExec;
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Get_Needed_Ropelength = {
		params ["_unit", "_maxLength"];
		private _ropeLength = ([_unit] call AUR_Get_Unit_Height_Above_Ground) + ((([_unit] call AUR_Get_Unit_Height_Above_Ground) / 10) min 5);	// get required rope length: height plus 10% or 5 meter, dependent on which value is lower
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Get_Needed_Ropelength) _ropeLength: ", _ropeLength];
		if (_ropeLength > _maxLength) then {_ropeLength = _maxLength};
		_ropeLength
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Get_Unit_Height_Above_Ground = {
		params ["_unit"];
		(ASLtoAGL (getPosASL _unit)) #2;
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Position_GetPos_Z = {   																												// get height from a position [x,y,z] to the next surface lying beneath. Over water, the height above sea level will be returned.
		params ["_unit", "_unitStartPosition", "_rappelPoint", "_rappelDirection"];
		private ["_dummy", "_z"];
		/* 
			OK, a bit complicated. For the rope length to be calculated correctly, we need to have the height from unit's start
			position to the next surface lying underneath. In more complex situations, like from one building to another, or 
			from a ship in water to another boat beneath, correct height is only found by 'getPos'. But getPos has the disadvantage,
			that it	will give values near zero, if the position measured from lies beneath, but near the model the unit is rappelling 
			from. I can only guess, that it has something to do with the boundaries of the model, which are wider than the optic 
			appearance of the model itself. As a workaround, we will check for the height as long as we get some reasonable value 
			by gradually increasing	the distance of the height measurement from the object the unit wants to rappel from. 
			Due to the nature of complex 3D worlds, this could lead to imprecise measurements. But is is the only possible way I
			know.
			I will leave this documentation for someone brighter than me wondering. And do a better solution.
		*/
		for "_i" from 2 to 10 do {	
			_unitStartPosition = _rappelPoint vectorAdd (_rappelDirection vectorMultiply _i);								// check height 2m to 10m out from the rappel point	
			_unitStartPosition set [2, getPosASL _unit #2];
			_dummy = "Sign_Arrow_Blue_F" createVehicle _unitStartPosition;
			hideObjectGlobal _dummy;
			_dummy enableSimulation false;
			_dummy allowDamage false;
			_dummy setPosASL _unitStartPosition;
			_z = getPos _dummy #2;
			deleteVehicle _dummy;
			// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Position_GetPos_Z) _unitStartPosition: ", _unitStartPosition, ", z: ", _z];
			if ((getPos _dummy #2) > AUR_minimalRappelHeight) exitWith {
				// diag_log formatText ["%1%2%3", time, "s  (AUR_Position_GetPos_Z) exit at vector: ", _i];
			};
		};
		if (_z < AUR_minimalRappelHeight) then {
			_z = [_unit] call AUR_Get_Unit_Height_Above_Ground;																// security check, in case getPos fails for some reason
		};
		_z
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Get_Inventory_Ropelength = {
		// params ["_unit", "_rappelPoint", "_rappelDirection"];
		params [["_unit", objNull], ["_rappelPoint", []], ["_rappelDirection", []]];
		if (isNull _unit || count _rappelPoint == 0 || count _rappelDirection == 0) exitWith {};
		private _unitStartPosition = [_unit, _rappelPoint, _rappelDirection] call AUR_Get_Unit_Start_Position;
		private _startPositionHeight = [_unit, _unitStartPosition, _rappelPoint, _rappelDirection] call AUR_Position_GetPos_Z;
		private _neededLength = _startPositionHeight + ((_startPositionHeight / 10) min 5);  													// get a length of required height plus a length of 10% or 5 meter, dependent on which value is lower
		// diag_log formatText ["%1%2%3%4%5%6%7", time, "s  (AUR_Get_Inventory_Ropelength) _unitStartPosition: ", _unitStartPosition, ", _startPositionHeight: ", _startPositionHeight, ", _neededLength: ", _neededLength];
		private _unitInventoryRopes = [_unit] call AUR_Get_Unit_Inventory_Rope_Types;															// build arrays containing unit's rappelling ropes and respective lengths 
		private _unitRopes = _unitInventoryRopes #0;
		private _ropeLengths = _unitInventoryRopes #1;
		private _removedRopes = [];
		private _ropeLength = 0;
		private ["_index", "_rope", "_length"];
		while {_neededLength > 0 && ((count _unitRopes) > 0)} do {
			_index = [_ropeLengths, _neededLength] call AUR_Get_Shortest_Required_Rope_Length;											// let's remove ropes somewhat intelligent
			_rope = _unitRopes #_index;
			_unit removeItem _rope;
			_removedRopes pushBack _rope;
			_length = _ropeLengths #_index;
			_neededLength = _neededLength - _length;
			_ropeLength = _ropeLength + _length;
			if (!(_rope in (items _unit))) then {
				_unitRopes deleteAt _index;
				_ropeLengths deleteAt _index;
			};
		};
		_unit setVariable ["AUR_rappellingRemovedRopes", _removedRopes];
		_ropeLength
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Rappel_Rope_Check = {
		params ["_unit"];
		private _rope = false;
		{if (_x select 0 in (items _unit)) exitWith {_rope = true}} forEach AUR_rappellingRopes;
		_rope
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Rappel_Climb_To_Top_Action = {
		params ["_player"];
		_player setVariable ["AUR_climbToTop", true];
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Rappel_Climb_To_Top_Action_Check = {
		params ["_player"];
		if !(_player getVariable ["AUR_isRappelling", false]) exitWith {false};
		private _topRope = player getVariable ["AUR_rappelRopeTop", nil];
		if (isNil "_topRope") exitWith {false};
		if (ropeLength _topRope > 1) exitWith {false};
		true
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Rappel_Detach_Action_Check = {
		params ["_unit"];
		if !(_unit getVariable ["AUR_isRappelling", false]) exitWith {false};
		true
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Rappel_Detach_Action = {
		params [["_unit", objNull]];
		if (isNull _unit) exitWith {};
		_unit setVariable ["AUR_detachRope", true];
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Rappel_Attach_Action_Check = {
		params ["_player"];
		if (_player getVariable ["AUR_isRappelling", false]) exitWith {false};  									// false, if player is rappelling
		if (Aur_advancedRappellingItemsNeeded == 2 && !("AUR_Rappel_Gear" in (items _player))) exitWith {false};	// false, if harness is needed for rappelling, and player has no harness in his inventory
		if (vehicle _player != _player) exitWith {false};															// false, if player is in some vehicle
		private _stats = [_player] call AUR_Get_Nearest_Rope;
		if (count _stats == 0) exitWith {false};
		true
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Get_Nearest_Rope = {
		params [["_unit", objNull], ["_returnItem", false]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Get_Nearest_Rope)  _unit: ", _unit];
		if (isNull _unit) exitWith {[]};
		private _rappelItems = (nearestObjects [_unit, ["AUR_RopeSmallWeight", "Land_Can_V2_F"], 1.5]) select {_x getVariable ["AUR_rappelRopeFree", false]};
		if (count _rappelItems == 0) then {
			_rappelItems = (nearestObjects [(getPos _unit vectorAdd [0, 0, 2]), ["AUR_RopeSmallWeight", "Land_Can_V2_F"], 1.5]) select {_x getVariable ["AUR_rappelRopeFree", false]};
		};
		if (count _rappelItems == 0) exitWith {[]};
		private _item = _rappelItems #0;
		if (_returnItem) exitWith {_item};
		private _stats = _item getVariable ["AUR_rappelItemStats", []];
		if (count _stats == 0) then {deleteVehicle _item};
		// if (_returnItem) exitWith {_item};
		_stats
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Rappel_Attach_Action = {
		params [["_player", objNull]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Rappel_Attach_Action)  _player: ", _player];
		if (isNull _player) exitWith {};
		private _item = [_player, true] call AUR_Get_Nearest_Rope;
		if (isNull _item) exitWith {};
		private _stats = _item getVariable ["AUR_rappelItemStats", []];
		if (count _stats == 0) exitWith {};
		private _partner = _stats #0;
		private _freeRope = _stats #1;
		private _rappelPoint = _stats #2;
		private _rappelDirection = _stats #3;
		private _usedRopes = _stats #4;
		_player setVariable ["AUR_rappellingRemovedRopes", _usedRopes];
		private _ropeLength = [_usedRopes] call AUR_Get_Rope_Length;
		private _unitPreRappelPosition = _stats #5;
		deleteVehicle _item;
		deleteVehicle _partner;
		ropeDestroy _freeRope;
		_player setVariable ["AUR_rappelAttach", true];
		if (abs(((getPosASL _player #2) - (_rappelPoint #2))) > 3) then {
			[_player, _rappelPoint, _rappelDirection, _ropeLength, _unitPreRappelPosition] call AUR_Rappel;										// player start point is at lower end
		} else {
			[_player, _rappelPoint, _rappelDirection, _ropeLength] call AUR_Rappel;																// player start point is at upper end
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Detach_Rope_Action_Check = {
		params [["_player", objNull]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Detach_Rope_Action_Check)  _player: ", _player];
		if (isNull _player) exitWith {false};
		if (_player getVariable ["AUR_isRappelling", false]) exitWith {false};
		if (AUR_advancedRappellingRopesHandling != 2) exitWith {false};
		if (vehicle _player != _player) exitWith {false};		
		private _stats = [_player] call AUR_Get_Nearest_Rope;
		if (count _stats == 0) exitWith {false};
		true
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Detach_Rope_Action = {
		params [["_unit", objNull], ["_add", true], ["_item", objNull]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Detach_Rope_Action)  _unit: ", _unit];
		if (isNull _unit) exitWith {};
		if (isNull _item) then {
			_item = [_unit, true] call AUR_Get_Nearest_Rope;
			if (isNull _item) exitWith {};
		};
		if (isNull _item) exitWith {};
		private _stats = _item getVariable ["AUR_rappelItemStats", []];
		if (count _stats == 0) exitWith {};
		private _partner = _stats #0;
		private _freeRope = _stats #1;
		private _usedRopes = _stats #4;
		// diag_log formatText ["%1%2%3", time, "s  (AUR_Detach_Rope_Action) _usedRopes: ", _usedRopes];
		deleteVehicle _item;
		deleteVehicle _partner;
		ropeDestroy _freeRope;
		if (_add) then {[_unit, _usedRopes] call AUR_Inventory_Add_Ropes};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Get_Rope_Length = {																											// get combined length of all ropes
		params ["_ropes"];
		private _length = 0;
		private ["_rope"];
		{
			_rope = _x;
			{
				if (_x #0 == _rope) exitWith {
					_length = _length + (_x #1);
				};
			} forEach AUR_rappellingRopes;
		} forEach _ropes;
		// diag_log formatText ["%1%2%3", time, "s  (AUR_Get_Rope_Length) _length: ", _length];
		_length
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Get_AI_Units_Ready_To_Rappel = {
		params ["_player"];
		if (leader _player != _player) exitWith {[]};
		private _hasAiUnits = false;
		{
			if (!isPlayer _x) exitWith {_hasAiUnits = true};
		} forEach units _player;
		if (!_hasAiUnits) exitWith {[]};
		private _canRappel = [_player] call AUR_Rappel_Action_Check;
		private _isRappelling = _player getVariable ["AUR_isRappelling", false];
		private _didRappel = (diag_tickTime - (_player getVariable ["AUR_rappellingLastStartedTime", 0])) < 300;
		private _aiUnitsReady = [];
		if (_canRappel || _isRappelling || _didRappel) then {
			private _rappelPoint = _player getVariable ["AUR_rappellingLastRappelPoint", []];
			private _rappelPosition = [0, 0, 0];
			if (count _rappelPoint > 0) then {
				_rappelPosition = _rappelPoint #0;
			};
			if (_canRappel) then {
				_rappelPosition = getPosASL _player;
			};
			{
				if (!isPlayer _x && 
					_rappelPosition distance _x < 15 && 
					abs ((_rappelPosition #2) - ((getPosASL _x) #2)) < 4 && 
					not (_x getVariable ["AUR_isRappelling",false]) && 
					alive _x && vehicle _x == _x &&
					(Aur_advancedRappellingItemsNeeded == 0 || 
					(Aur_advancedRappellingItemsNeeded == 1 && ([_x] call AUR_Rappel_Rope_Check)) ||
					(Aur_advancedRappellingItemsNeeded == 2 && "AUR_Rappel_Gear" in (items _x) && ([_x] call AUR_Rappel_Rope_Check)))) 
				then {
					_aiUnitsReady pushBack _x;
				};
			} forEach units _player;
		};
		_aiUnitsReady
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Rappel_AI_Units_Action = {
		params ["_player"];
		private _aiUnits = [_player] call AUR_Get_AI_Units_Ready_To_Rappel;
		if (count _aiUnits == 0) exitWith {};																									// leave, if player does not any AI units ready for rappelling
		private _rappelPoint = _player getVariable ["AUR_rappellingLastRappelPoint", []];
		if ([_player] call AUR_Rappel_Action_Check) then {
			_rappelPoint = [_player, "POSITION"] call AUR_Find_Nearby_Rappel_Point;	
		};
		private _index = 0;
		private _allRappelPoints = _rappelPoint #2;
		
		if (count _rappelPoint > 0) then {
			{
				if (!(_x getVariable ["AUR_isRappelling", false])) then {
					private _ropeLength = [_x, 100] call AUR_Get_Needed_Ropelength;																// get needed rope length
					if (Aur_advancedRappellingItemsNeeded != 0) then {
						_ropeLength = [_x, _allRappelPoints select (_index mod 3), _rappelPoint #1] call AUR_Get_Inventory_Ropelength;	// try to get needed length with ropes from unit's inventory 					
					};
					[_x, _allRappelPoints select (_index mod 3), _rappelPoint #1, _ropeLength] spawn AUR_Rappel;
					sleep 5;
				};
				_index = _index + 1;
			} forEach (_aiUnits);
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Rappel_AI_Units_Action_Check = {
		params ["_player"];
		private _future = _player getVariable "AUR_rappelAImutex";
		if (time < _future) exitWith {
			_player getVariable "AUR_rappelAImutexLastCheck";
		};
		_player setVariable ["AUR_rappelAImutex", time + AUR_aiRappelCheckInterval];
		if (leader _player != _player) exitWith {
			_player setVariable ["AUR_rappelAImutexLastCheck", false];
			false
		};
		private _hasAiUnits = false;
		{
			if (!isPlayer _x) exitWith {_hasAiUnits = true};
		} forEach units _player;
		if (!_hasAiUnits) exitWith {
			_player setVariable ["AUR_rappelAImutexLastCheck", false];
			false
		};
		if ((count ([_player] call AUR_Get_AI_Units_Ready_To_Rappel)) == 0) exitWith {
			_player setVariable ["AUR_rappelAImutexLastCheck", false];
			false
		};
		_player setVariable ["AUR_rappelAImutexLastCheck", true];
		true
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Get_Unit_Start_Position = {
		params ["_unit", "_rappelPoint", "_rappelDirection"];
		private _unitStartPosition = getPosASL _unit;
		_unitStartPosition = _rappelPoint vectorAdd (_rappelDirection vectorMultiply 2);								// start player rappelling 2m out from the rappel point		
		_unitStartPosition set [2, getPosASL _unit #2];
		_unitStartPosition
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Rappel = {
		params ["_unit", "_rappelPoint", "_rappelDirection", "_ropeLength", "_unitPreRappelPosition"];
		_unit setVariable ["AUR_isRappelling", true, true];
		private _unitStartPosition = getPosASL _unit;
		if (isNil {_unitPreRappelPosition}) then {																								// lower start position
			_unitPreRappelPosition = getPosASL _unit;
			_unitStartPosition = [_unit, _rappelPoint, _rappelDirection] call AUR_Get_Unit_Start_Position;
			_unit setPosWorld _unitStartPosition;
		};
		private _anchor = createVehicle ["Land_Can_V2_F", _unit, [], 0, "CAN_COLLIDE"];															// create anchor for rope (at rappel point)
		hideObjectGlobal _anchor;
		_anchor enableSimulation false;
		_anchor allowDamage false;
		[[_anchor], "AUR_Hide_Object_Global"] call AUR_RemoteExecServer;
		private _vehicle = "AUR_RopeSmallWeight";
		private _rappelDevice = createVehicle [_vehicle, _unit, [], 0, "CAN_COLLIDE"];															// create rappel device (attached to player)
		hideObjectGlobal _rappelDevice;
		_rappelDevice setPosWorld _unitStartPosition;
		_rappelDevice allowDamage false;
		[[_rappelDevice], "AUR_Hide_Object_Global"] call AUR_RemoteExecServer;
		[[_unit, _rappelDevice, _anchor], "AUR_Play_Rappelling_Sounds_Global"] call AUR_RemoteExecServer;
		
		private _heightDifference =  abs((_unitStartPosition #2) - (_rappelPoint #2));
		private _lengthRopeAbove = 1;
		private _lengthRopeBelow = _ropeLength - 1;
		if (( _unit getVariable ["AUR_rappelAttach", false]) && _heightDifference > 3) then {														// lower start position
			_lengthRopeAbove = _heightDifference - 1;																								// if starting at lower position, first rope should be height difference between lower position and upper rappelling point, minus 1 meter; to prevent having very long ropes between climber and upper rappelling point.
			_lengthRopeBelow = (_ropeLength - _lengthRopeAbove) max 2;																				
		};
		private _ropeBelowUnit = ropeCreate [_rappelDevice, [-0.12, -0.10, 0.15], _lengthRopeBelow];	
		_ropeBelowUnit allowDamage false;
		private _ropeAboveUnit = ropeCreate [_rappelDevice, [0, 0.2, 0], _anchor, [0, 0, 0], _lengthRopeAbove];
		_ropeAboveUnit allowDamage false;		
		_anchor setPosWorld _rappelPoint;
		_anchor setVariable ["AUR_rappelRopeFree", false, true];																				// set anchor busy; only useful in case of persistent ropes; only one climber allowed per rope
		
		_unit setVariable ["AUR_rappelRopeTop", _ropeAboveUnit];
		_unit setVariable ["AUR_rappelRopeBottom", _ropeBelowUnit];
		_unit setVariable ["AUR_rappelRopeLength", _ropeLength];
		
		[_unit] spawn AUR_Enable_Rappelling_Animation;
		_unit setVectorDir (_rappelDirection vectorMultiply -1);																				// make player face the wall he's rappelling on
		AUR_decendRopeKeyDownHandler = -1;
		AUR_ropeKeyUpHandler = -1;
		if (_unit == player) then {	
			[] spawn AUR_Handle_Player_Rappelling;
		} else {
			[_unit, _anchor] spawn AUR_Handle_AI_Rappelling;
		};
		
		private _gravityAccelerationVec = [0, 0, -9.8];
		private _velocityVec = [0, 0, 0];
		private _lastTime = diag_tickTime;
		private _lastPosition = AGLtoASL (_rappelDevice modelToWorldVisual [0, 0, 0]);
		private _walkingOnWallForce = [0, 0, 0];
		private _lastAiJumpTime = diag_tickTime;
		private [
			"_currentTime",
			"_timeSinceLastUpdate",
			"_environmentWindVelocity",
			"_unitWindVelocity",
			"_totalWindVelocity",
			"_totalWindForce",
			"_accelerationVec",
			"_newPosition",
			"_surfaceVector",
			"_radius",
			"_intersectionTests",
			"_axis1",
			"_axis2",
			"_directionUnitVector",
			"_intersectStartASL",
			"_intersectEndASL",
			"_surfaces",
			"_objectFileName",
			"_jumpPressed",
			"_jumpPressedTime",
			"_leftDown",
			"_rightDown"
		];
		while {
			alive _unit && 
			vehicle _unit == _unit && 
			ropeLength _ropeBelowUnit > 0.5 && 
			!(_unit getVariable ["AUR_climbToTop", false]) && 
			!(_unit getVariable ["AUR_detachRope", false])
		} do {
			_currentTime = diag_tickTime;
			_timeSinceLastUpdate = _currentTime - _lastTime;
			_lastTime = _currentTime;
			if (_timeSinceLastUpdate > 1) then {
				_timeSinceLastUpdate = 0;
			};

			_environmentWindVelocity = wind;
			_unitWindVelocity = _velocityVec vectorMultiply -1;
			_totalWindVelocity = _environmentWindVelocity vectorAdd _unitWindVelocity;
			_totalWindForce = _totalWindVelocity vectorMultiply (9.8 / 53);

			_accelerationVec = _gravityAccelerationVec vectorAdd _totalWindForce vectorAdd _walkingOnWallForce;
			_velocityVec = _velocityVec vectorAdd (_accelerationVec vectorMultiply _timeSinceLastUpdate);
			_newPosition = _lastPosition vectorAdd (_velocityVec vectorMultiply _timeSinceLastUpdate);

			if (_newPosition distance _rappelPoint > ((ropeLength _ropeAboveUnit) + 1)) then {
				_newPosition = (_rappelPoint) vectorAdd ((vectorNormalized ((_rappelPoint) vectorFromTo _newPosition)) vectorMultiply ((ropeLength _ropeAboveUnit) + 1));
				_surfaceVector = (vectorNormalized (_newPosition vectorFromTo (_rappelPoint)));
				_velocityVec = _velocityVec vectorAdd ((_surfaceVector vectorMultiply (_velocityVec vectorDotProduct _surfaceVector)) vectorMultiply -1);
			};

			_radius = 0.85;
			_intersectionTests = 10;
			for "_i" from 0 to _intersectionTests do {
				_axis1 = cos ((360 / _intersectionTests) * _i);
				_axis2 = sin ((360 / _intersectionTests) * _i);
				{
					_directionUnitVector = vectorNormalized _x;
					_intersectStartASL = _newPosition;
					_intersectEndASL = _newPosition vectorAdd (_directionUnitVector vectorMultiply _radius);
					_surfaces = lineIntersectsSurfaces [_intersectStartASL, _intersectEndASL, _unit, objNull, true, 10, "FIRE", "NONE"];
					{
						_x params ["_intersectionPositionASL", "_surfaceNormal", "_intersectionObject"];
						_objectFileName = str _intersectionObject;
						if ((_objectFileName find "rope") == -1 && not (_intersectionObject isKindOf "RopeSegment") && (_objectFileName find " t_") == -1 && (_objectFileName find " b_") == -1) then {
							if (_newPosition distance _intersectionPositionASL < 1) then {
								_newPosition = _intersectionPositionASL vectorAdd ((vectorNormalized (_intersectEndASL vectorFromTo _intersectStartASL)) vectorMultiply (_radius));
							};
							_velocityVec = _velocityVec vectorAdd (( _surfaceNormal vectorMultiply (_velocityVec vectorDotProduct _surfaceNormal)) vectorMultiply -1);
						};
					} forEach _surfaces;
				} forEach [[_axis1, _axis2, 0], [_axis1, 0, _axis2], [0, _axis1, _axis2]];
			};

			_jumpPressed = _unit getVariable ["AUR_JUMP_PRESSED", false];
			_jumpPressedTime = _unit getVariable ["AUR_JUMP_PRESSED_TIME", 0];
			_leftDown = _unit getVariable ["AUR_LEFT_DOWN", false];
			_rightDown = _unit getVariable ["AUR_RIGHT_DOWN", false];

			if (_unit != player) then {			// Simulate AI jumping off wall randomly
				if (diag_tickTime - _lastAiJumpTime > (random 30) max 5) then {
					_jumpPressed = true;
					_jumpPressedTime = 0;
					_lastAiJumpTime = diag_tickTime;
				};
			};

			if (_jumpPressed || _leftDown || _rightDown) then {
				_intersectStartASL = _newPosition;
				_intersectEndASL = _intersectStartASL vectorAdd (vectorDir _unit vectorMultiply (_radius + 0.3));
				_surfaces = lineIntersectsSurfaces [_intersectStartASL, _intersectEndASL, _unit, objNull, true, 10, "GEOM", "NONE"];						// Get the surface normal of the surface the player is hanging against
				_isAgainstSurface = false;
				{
					_x params ["_intersectionPositionASL", "_surfaceNormal", "_intersectionObject"];
					_objectFileName = str _intersectionObject;
					if((_objectFileName find "rope") == -1 && not (_intersectionObject isKindOf "RopeSegment") && (_objectFileName find " t_") == -1 && (_objectFileName find " b_") == -1 ) exitWith {
						_isAgainstSurface = true;
					};
				} forEach _surfaces;

				if (_isAgainstSurface) then {
					if (_jumpPressed) then {
						_jumpForce = ((( 1.5 min _jumpPressedTime ) / 1.5) * 4.5) max 2.5;
						_velocityVec = _velocityVec vectorAdd (vectorDir _unit vectorMultiply (_jumpForce * -1));
						_unit setVariable ["AUR_JUMP_PRESSED", false];
					};
					if (_rightDown) then {
						_walkingOnWallForce = (vectorNormalized ((vectorDir _unit) vectorCrossProduct [0, 0, 1])) vectorMultiply 1;
					};
					if (_leftDown) then {
						_walkingOnWallForce = (vectorNormalized ((vectorDir _unit) vectorCrossProduct [0, 0, -1])) vectorMultiply 1;
					};
					if (_rightDown && _leftDown) then {
						_walkingOnWallForce = [0, 0, 0];
					}
				} else {
					_unit setVariable ["AUR_JUMP_PRESSED", false];
				};
			} else {
				_walkingOnWallForce = [0, 0, 0];
			};

			_rappelDevice setPosWorld (_newPosition vectorAdd (_velocityVec vectorMultiply 0.1));
			_rappelDevice setVectorDir (vectorDir _unit); 
			_unit setPosWorld (_newPosition vectorAdd [0, 0, -0.6]);
			_unit setVelocity [0, 0, 0];

			_lastPosition = _newPosition;
			_topRope = _unit getVariable ["AUR_rappelRopeTop", nil];
			
			if (!isNil "_topRope" && Aur_advancedRappellingItemsNeeded != 0 && (_ropeLength < ((ropeLength _topRope) -5))) then {
				_unit setVariable ["AUR_detachRope", true];
			};
			
			if (eyePos _unit #2 < -0.5) exitWith {};																															// no underwater rappelling
			if (
				_unit != player && 
				ropeLength _ropeAboveUnit > 3 && 
				ropeLength _ropeAboveUnit > (((getPosASL _anchor #2) - (getPosASL _unit #2)) + 2) &&
				getPos _unit #2 < 2
			) exitWith {
				// diag_log formatText ["%1%2%3%4%5%6%7", time, "s  (AUR_Rappel) AI exit 2. length _ropeAboveUnit: ", ropeLength _ropeAboveUnit, ", height anchor: ", getPosASL _anchor #2, ", height unit: ", getPosASL _unit #2];
			};	// no endless unwinding at the bottom, when rope is very long (bugs sometimes, only for AI ATM)
			if (lifeState _unit != "HEALTHY" && lifeState _unit != "INJURED") exitWith {};																						// detach, if unit is in any other state than healthy or injured
			
			sleep 0.01;
		};
		
		if (ropeLength _ropeBelowUnit > 1 && alive _unit && vehicle _unit == _unit && not (_unit getVariable ["AUR_climbToTop", false])) then {		
			_unitStartASLIntersect = getPosASL _unit;
			_unitEndASLIntersect = [_unitStartASLIntersect #0, _unitStartASLIntersect #1, (_unitStartASLIntersect #2) - 5];
			_surfaces = lineIntersectsSurfaces [_unitStartASLIntersect, _unitEndASLIntersect, _unit, objNull, true, 10];
			_intersectionASL = [];
			{
				scopeName "surfaceLoop";
				_intersectionObject = _x select 2;
				_objectFileName = str _intersectionObject;
				if ((_objectFileName find " t_") == -1 && (_objectFileName find " b_") == -1) then {
					_intersectionASL = _x select 0;
					breakOut "surfaceLoop";
				};
			} forEach _surfaces;
			
			if (count _intersectionASL != 0) then {
				_unit allowDamage false;
				_unit setPosASL _intersectionASL;
			};		

			if (_unit getVariable ["AUR_detachRope", false]) then {
				if (count _intersectionASL == 0) then {
					_unit allowDamage true;																																		// player detached from rope. Don't prevent damage if we didn't find a position on the ground
				};	
			};
		};
		
		private _endsRopeBelowUnit = ropeEndPosition _ropeBelowUnit;
		ropeDestroy _ropeAboveUnit;
		ropeDestroy _ropeBelowUnit;
		deleteVehicle _rappelDevice;
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Rappel) AUR_advancedRappellingRopesHandling: ", AUR_advancedRappellingRopesHandling], ", Aur_advancedRappellingItemsNeeded: ", Aur_advancedRappellingItemsNeeded;
		[_unit, _anchor, _endsRopeBelowUnit, _ropeLength, _rappelPoint, _rappelDirection, _unitPreRappelPosition] call AUR_Rappelling_Ropes_Handling;							// rope handling after detaching from rope
		
		_unit setVariable ["AUR_isRappelling", nil, true];
		_unit setVariable ["AUR_rappelRopeTop", nil];
		_unit setVariable ["AUR_rappelRopeBottom", nil];
		_unit setVariable ["AUR_rappelRopeLength", nil];
		_unit setVariable ["AUR_climbToTop", nil];
		_unit setVariable ["AUR_detachRope", nil];
		_unit setVariable ["AUR_animationMove", nil, true];
		_unit setVariable ["AUR_rappelAttach", nil];
		_unit setVariable ["AUR_rappellingRemovedRopes", nil];
		if (AUR_decendRopeKeyDownHandler != -1) then {			
			(findDisplay 46) displayRemoveEventHandler ["KeyDown", AUR_decendRopeKeyDownHandler];
		};
		if (AUR_ropeKeyUpHandler != -1) then {			
			(findDisplay 46) displayRemoveEventHandler ["KeyUp", AUR_ropeKeyUpHandler];
		};
		sleep 1;
		_unit allowDamage true;
	}; // - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Handle_Player_Rappelling = {
		if (!isNil "AUR_showRappellingHint" && {AUR_showRappellingHint}) then {
			hint composeText [
				localize "STR_AUR_KEYS_RAPPELLING",
				lineBreak,
				format[localize "STR_AUR_KEY_DOWN", actionKeysNames "MoveBack"],
				lineBreak, 
				format[localize "STR_AUR_KEY_UP", actionKeysNames "MoveForward"],
				lineBreak, 
				format[localize "STR_AUR_KEY_LEFT", actionKeysNames "TurnLeft"],
				lineBreak, 
				format[localize "STR_AUR_KEY_RIGHT", actionKeysNames "TurnRight"],
				lineBreak, 
				format[localize "STR_AUR_KEY_TURBO", actionKeysNames "Turbo"]
			];
		};
		AUR_decendRopeKeyDownHandler = (findDisplay 46) displayAddEventHandler ["KeyDown", {
			if (_this select 1 in (actionKeys "MoveBack")) then {
				private _ropeLength = player getVariable ["AUR_rappelRopeLength", 100];
				private _topRope = player getVariable ["AUR_rappelRopeTop", nil];
				if (!isNil "_topRope") then {
					if ((ropeLength _topRope) + 1 < _ropeLength) then {
						private _sinkRate = AUR_advancedRappellingVelocity * 2;
						if (_sinkRate > 6) then {_sinkRate = 6};
						ropeUnwind [_topRope, _sinkRate, ((ropeLength _topRope) + (AUR_advancedRappellingVelocity / 10)) min _ropeLength];
						private _bottomRope = player getVariable ["AUR_rappelRopeBottom", nil];
						if (!isNil "_bottomRope") then {
							ropeUnwind [_bottomRope, _sinkRate, ((ropeLength _bottomRope) - (AUR_advancedRappellingVelocity / 10)) max 0];
						};
					};
				};
			};
			if (_this select 1 in (actionKeys "MoveForward")) then {
				private _ropeLength = player getVariable ["AUR_rappelRopeLength", 100];
				private _topRope = player getVariable ["AUR_rappelRopeTop", nil];
				if (!isNil "_topRope") then {
					private _climbVelocity = AUR_advancedRappellingVelocity / 10;
					if (_climbVelocity > 0.2) then {_climbVelocity = 0.2};
					private _climbRate = AUR_advancedRappellingVelocity;
					if (_climbRate > 2) then {_climbRate = 2};
					ropeUnwind [_topRope, _climbRate, ((ropeLength _topRope) - _climbVelocity) min _ropeLength];
					private _bottomRope = player getVariable ["AUR_rappelRopeBottom", nil];
					if (!isNil "_bottomRope") then {
						ropeUnwind [ _bottomRope, _climbRate, ((ropeLength _bottomRope) + _climbVelocity) max 0];
					};
				};
			};
			if (_this select 1 in (actionKeys "Turbo") && player getVariable ["AUR_JUMP_PRESSED_START", 0] == 0) then {
				player setVariable ["AUR_JUMP_PRESSED_START", diag_tickTime];
			};
			if (_this select 1 in (actionKeys "TurnRight")) then {
				player setVariable ["AUR_RIGHT_DOWN", true];
			};
			if (_this select 1 in (actionKeys "TurnLeft")) then {
				player setVariable ["AUR_LEFT_DOWN", true];
			};
		}];
		AUR_ropeKeyUpHandler = (findDisplay 46) displayAddEventHandler ["KeyUp", {
			if (_this select 1 in (actionKeys "Turbo")) then {
				player setVariable ["AUR_JUMP_PRESSED", true];
				player setVariable ["AUR_JUMP_PRESSED_TIME", diag_tickTime - (player getVariable ["AUR_JUMP_PRESSED_START", diag_tickTime])];
				player setVariable ["AUR_JUMP_PRESSED_START", 0];	
			};
			if (_this select 1 in (actionKeys "TurnRight")) then {
				player setVariable ["AUR_RIGHT_DOWN", false];
			};
			if (_this select 1 in (actionKeys "TurnLeft")) then {
				player setVariable ["AUR_LEFT_DOWN", false];
			};
		}];
	};
	
	AUR_Handle_AI_Rappelling = {
		params [["_unit", objNull], ["_anchor", objNull]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Handle_AI_Rappelling)  _unit: ", _unit, ", _anchor: ", _anchor];
		if (isNull _unit) exitWith {};
		sleep 1;
		private _ropeLength = _unit getVariable ["AUR_rappelRopeLength", 100];													// get rope length of rope in unit's inventory
		private _topRope = _unit getVariable ["AUR_rappelRopeTop", nil];
		private _bottomRope = _unit getVariable ["AUR_rappelRopeBottom", nil];
		
		private _dummy = "Sign_Arrow_Blue_F" createVehicle ropeEndPosition _bottomRope #1;
		hideObjectGlobal _dummy;
		_dummy enableSimulation false;
		_dummy allowDamage false;
		_dummy setPosASL ropeEndPosition _bottomRope #1;
		private _ropeEndHeight = getPos _dummy #2;
		deleteVehicle _dummy;
		
		if (_ropeEndHeight > 4) exitWith {
			sleep 3;
			_unit groupChat format[localize "STR_AUR_ROPE_TOO_SHORT", _ropeLength];	
			sleep 3;
			_unit setVariable ["AUR_climbToTop", true];	
			sleep 2;
			if !(isNull _anchor) then {
				[_unit, true, _anchor] call AUR_Detach_Rope_Action;																			// return rope to AI backpack
			};
		};
		
		private _randomSpeedFactor = ((random 10) - 5) / 10;																					// + / - 0.5 m / s random speed add
		private _sinkRate = AUR_advancedRappellingVelocity * 2;																				// set sink rate in meter per second dependent on CBA slider setting
		if (_sinkRate > 6) then {_sinkRate = 6};																								// do not allow super human velocities
		_sinkRate = _sinkRate + _randomSpeedFactor;
		while {!isNil "_topRope" && (ropeLength _topRope) + 1 < _ropeLength && (ropeLength _bottomRope) > 1 && (getPos _unit #2) > 2} do {		// rappel down AI unit, until rope end or less than 3 m above bottom
			ropeUnwind [_topRope, _sinkRate, ((ropeLength _topRope) + (AUR_advancedRappellingVelocity / 10)) min _ropeLength];
			if (!isNil "_bottomRope") then {
				ropeUnwind [_bottomRope, _sinkRate, ((ropeLength _bottomRope) - (AUR_advancedRappellingVelocity / 10)) max 0];
			};
			sleep 0.04;
			if (lifeState _unit != "HEALTHY" && lifeState _unit != "INJURED") exitWith {};	
		};
		if ((getPos _unit #2) < 3) exitWith {
			_unit setVariable ["AUR_detachRope", true];
			// diag_log formatText ["%1%2%3%4%5%6%7", time, "s  (AUR_Rappel) AI exit 1. _topRope: ", _topRope, ", _ropeLength: ", _ropeLength, ", getPosATL: ", getPosATL _unit #2];
		};																																		// detach AI unit from rope, if it's height above the surface is 3 m or less, then leave loop
		sleep 3;	
		_unit groupChat format[localize "STR_AUR_ROPE_TOO_SHORT", _ropeLength];																	// AI complains about rope too short
		sleep 3;
		private ["_climbVelocity", "_climbRate"];
		while {!isNil "_topRope" && (lifeState _unit == "HEALTHY" || lifeState _unit == "INJURED")} do {																											// after a short pause, AI unit will climb back up
			_climbVelocity = AUR_advancedRappellingVelocity / 10;
			if (_climbVelocity > 0.2) then {_climbVelocity = 0.2};
			_climbRate = AUR_advancedRappellingVelocity;
			if (_climbRate > 2) then {_climbRate = 2};
			ropeUnwind [_topRope, _climbRate, ((ropeLength _topRope) - _climbVelocity) min _ropeLength];
			if (!isNil "_bottomRope") then {
				ropeUnwind [_bottomRope, _climbRate, ((ropeLength _bottomRope) + _climbVelocity) max 0];
			};
			if ((ropeLength _topRope) <= 1) exitWith {
				sleep 1;
				_unit setVariable ["AUR_climbToTop", true];																						// set true, once AI reaches top, then leave loop
			};
			sleep 0.04;
			// if (lifeState _unit != "HEALTHY" && lifeState _unit != "INJURED") exitWith {};	
		};
		if !(isNull _anchor) then {
			[_unit, true, _anchor] call AUR_Detach_Rope_Action;																			// return rope to AI backpack
		};
	}; // - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 	
	
	AUR_Rappelling_Ropes_Handling = {
		params [["_unit", objNull], ["_anchor", objNull], ["_endsRopeBelowUnit", []], ["_ropeLength", 0], ["_rappelPoint", []], ["_rappelDirection", []], ["_unitPreRappelPosition", []]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Rappelling_Ropes_Handling)  _unit: ", _unit];
		if (isNull _unit || isNull _anchor || count _endsRopeBelowUnit == 0 || _ropeLength == 0 || count _rappelPoint == 0 || count _rappelDirection == 0 || count _unitPreRappelPosition == 0) exitWith {};	
		if (AUR_advancedRappellingRopesHandling != 2) then {deleteVehicle _anchor};
		if (_unit getVariable ["AUR_climbToTop", false]) then {
			_unit allowDamage false;
			_unit setPosASL _unitPreRappelPosition;
		};
		private _usedRopes =  _unit getVariable ["AUR_rappellingRemovedRopes", []];
		if (AUR_advancedRappellingRopesHandling == 2) then {																													// let's try to leave a persistent rope hanging																																		// briefly set anchor where unit started; for the free rope to fall nicely to the ground instead of entangling at upper rappelling position 
			[_unit, _anchor, _endsRopeBelowUnit, _ropeLength, _rappelPoint, _rappelDirection, _usedRopes, _unitPreRappelPosition] call AUR_Create_Persistent_Rope;
		};
		if (Aur_advancedRappellingItemsNeeded != 0) then {
			if (count _usedRopes == 0) exitWith {};
			
			if (AUR_advancedRappellingRopesHandling == 0) then {																												// If CBA setting 'Ropes Handling After Rappelling' says 'Always Keep In Inventory', once rappelling unit arrives at the bottom, add used ropes to units inventory	
				[_unit, _usedRopes] call AUR_Inventory_Add_Ropes;
			};
			if (AUR_advancedRappellingRopesHandling == 1) then {																												// If CBA setting 'Ropes Handling After Rappelling' says 'Leave Ropes At Start', once rappelling unit arrives at the bottom, and pile up those used at upper starting point
				_topRope = _unit getVariable ["AUR_rappelRopeTop", nil];
				if (!isNil "_topRope" && !(_unit getVariable ["AUR_rappelAttach", false])) then {
					if (_unit getVariable ["AUR_climbToTop", false]) then {
						[_unit, _usedRopes] call AUR_Inventory_Add_Ropes;
					} else {
						private _ropePile = "groundWeaponHolder" createVehicle _unitPreRappelPosition;
						_ropePile setPosASL _unitPreRappelPosition;
						{
							_ropePile addItemCargoGlobal [_x, 1];
						} forEach _usedRopes;		
					};
				};
			};
		};
	}; // - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Create_Persistent_Rope = {
		params [["_unit", objNull], ["_anchor", objNull], ["_endsRopeBelowUnit", []], ["_ropeLength", 0], ["_rappelPoint", []], ["_rappelDirection", []], ["_usedRopes", []], ["_unitPreRappelPosition", []]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Create_Persistent_Rope)  _unit: ", _unit];
		if (isNull _unit || isNull _anchor || count _endsRopeBelowUnit == 0 || _ropeLength == 0 || count _rappelPoint == 0 || count _rappelDirection == 0 || count _usedRopes == 0 || count _unitPreRappelPosition == 0) exitWith {};	
		private _bottomRopeEndWeight = createVehicle ["AUR_RopeSmallWeight", getPosASL _unit, [], 0, "CAN_COLLIDE"];														// create bottom rope end weight (begin of rope, has to be a TRANSPORT physics object, see https://community.bistudio.com/wiki/ropeCreate/transport)																								// hide object
		hideObjectGlobal _bottomRopeEndWeight;
		private _bottomRopeEndPosition = _endsRopeBelowUnit #1;
		_bottomRopeEndWeight setPos _bottomRopeEndPosition;
		_bottomRopeEndWeight allowDamage false;
		_anchor setPosWorld _unitStartPosition;	
		private _persistentRope = ropeCreate [_bottomRopeEndWeight, [0, 0, 0], _anchor, [0, 0, 0], _ropeLength];															// now, create the rope from the on the ground lying device up to the anchor, which is stil attached to the original rappelling position. Thus the illusion of a free hanging rope is created.
		_persistentRope allowDamage false;																																	// do not allow damage to rope
		sleep 0.3;
		[[_bottomRopeEndWeight], "AUR_Hide_Object_Global"] call AUR_RemoteExecServer;
		_anchor setPosWorld _rappelPoint;																																	// after rope was created and fell nicely, reset anchor to it's original position
		_anchor setVariable ["AUR_rappelRopeFree", true, true];																												// set anchor free in case of persistent ropes; only one climber allowed per rope
		_anchor setVariable ["AUR_rappelItemStats", [_bottomRopeEndWeight, _persistentRope, _rappelPoint, _rappelDirection, _usedRopes, _unitPreRappelPosition], true];		// memory anchor relevant 'stats'
		_bottomRopeEndWeight setVariable ["AUR_rappelRopeFree", true, true];																								// set rappel device busy in case of persistent ropes; only one climber allowed per rope
		_bottomRopeEndWeight setVariable ["AUR_rappelItemStats", [_anchor, _persistentRope, _rappelPoint, _rappelDirection, _usedRopes, _unitPreRappelPosition], true];		// memory rappel device relevant 'stats'					
		private _distance = _ropeLength min ((_bottomRopeEndWeight distance _anchor) + 2);
		[_anchor, _distance] spawn AUR_Check_Building;
		// diag_log formatText ["%1%2%3", time, "s  (AUR_Create_Persistent_Rope) _usedRopes: ", _usedRopes];
	}; // - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Check_Position = {
		params [["_bottomRopeEndWeight", objNull], ["_bottomRopeEndPosition", []]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Check_Position)  _bottomRopeEndWeight: ", _bottomRopeEndWeight];
		if (isNull _bottomRopeEndWeight || count _bottomRopeEndPosition == 0) exitWith {};
		while {!isNull _bottomRopeEndWeight} do {
			if (getpos _bottomRopeEndWeight #2 < -0.1) then {
				_bottomRopeEndWeight setpos [_bottomRopeEndPosition #0, _bottomRopeEndPosition #1, 0.1];
			};
			_velocity = velocity _bottomRopeEndWeight;
			if (vectorMagnitude _velocity > 0.1) then {
				_bottomRopeEndWeight setVelocity (_velocity vectorMultiply 0.8);
			};
			sleep 0.2;
		};
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Check_Position) Leaving _bottomRopeEndWeight: ", _bottomRopeEndWeight];
	}; // - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Check_Building = {																// make sure rope gets deleted once building rope is attached to gets destroyed
		params [["_anchor", objNull], ["_ropeLength", 0]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Check_Building)  _ropeLength: ", _ropeLength, ", _anchor: ", _anchor];
		if (isNull _anchor || _ropeLength == 0) exitWith {};
		private _building = nearestBuilding _anchor;
		if (isNull _building) exitWith {};												// leave, if no building found	
		if (_anchor distance _building > _ropeLength) exitWith {};						// leave, if no building in range
		waitUntil {sleep 2; isNull _anchor || isNull _building || !alive _building};
		if (isNull _anchor) exitWith {};												// leave, if anchor is gone
		[_anchor, false, _anchor] call AUR_Detach_Rope_Action;							// delete rope, in case building gets destroyed
	}; // - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Inventory_Add_Ropes = {
		params [["_unit", objNull], ["_addRopes", []]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Inventory_Add_Ropes)  _unit: ", _unit, ", _addRopes: ", _addRopes];
		if (isNull _unit || count _addRopes == 0 || Aur_advancedRappellingItemsNeeded == 0) exitWith {};
		private _unitContainers = [(backpackContainer _unit), (vestContainer _unit), (uniformContainer _unit)];
		{
			private _ropeToAdd = _x;
			{
				if (_x canAdd _ropeToAdd) exitWith {
					_x addItemCargoGlobal [_ropeToAdd, 1];
					_ropeToAdd = "";
				};
			} forEach _unitContainers;
			if (_ropeToAdd == "") then {_addRopes set [_forEachIndex, nil]};
		} forEach _addRopes;	
		private _rest = _addRopes arrayIntersect _addRopes;
		if (count _rest == 0) exitWith {};
		if (_unit == player) then {
			hint localize "STR_AUR_SOME_ROPES";
		} else {
			_unit groupChat localize "STR_AUR_SOME_ROPES";	
		};
		private _ropePile = "groundWeaponHolder" createVehicle(getPosASL _unit);
		_ropePile setPosASL (getPosASL _unit);
		{
			_ropePile addItemCargoGlobal [_x, 1];
		} forEach _rest;	
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Get_Unit_Inventory_Rope_Types = { 									// returns the types of ropes of unit's inventory and according lengths
		params [["_unit", objNull]];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Get_Unit_Inventory_Rope_Types)  _unit: ", _unit];
		if (isNull _unit) exitWith {};		
		private _unitRopes = [];
		private _ropeLengths = [];
		{
			private _rope = _x #0;
			private _length = _x #1;
			if (({_x == _rope} count items _unit) > 0) then {
				_unitRopes pushBack _rope;
				_ropeLengths pushBack _length;
			};
		} forEach AUR_rappellingRopes;	
		private _unitInventoryRopes = [_unitRopes, _ropeLengths];
		// diag_log formatText ["%1%2%3%4%5", time, "s  (AUR_Get_Unit_Inventory_Rope_Types) _unitInventoryRopes: ", _unitInventoryRopes];
		_unitInventoryRopes
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Get_Shortest_Required_Rope_Length = { 								// get the shortest rope, that is required for the needed length 
		params ["_ropeLengths", "_neededLength"];
		private _index = (count _ropeLengths) - 1;
		{
			if (_x >= _neededLength) exitWith {_index = _forEachIndex};
		} forEach _ropeLengths;	
		_index
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Enable_Rappelling_Animation_Global = {
		params ["_player"];
		[_player, true] remoteExec ["AUR_Enable_Rappelling_Animation", 0];
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Current_Weapon_Type_Selected = {
		params ["_player"];
		if (currentWeapon _player == handgunWeapon _player) exitWith {"HANDGUN"};
		if (currentWeapon _player == primaryWeapon _player) exitWith {"PRIMARY"};
		if (currentWeapon _player == secondaryWeapon _player) exitWith {"SECONDARY"};
		"OTHER"
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Enable_Rappelling_Animation = {
		params ["_unit", ["_globalExec", false]];
		if (local _unit && _globalExec) exitWith {};
		if (local _unit && !_globalExec) then {
			[[_unit], "AUR_Enable_Rappelling_Animation_Global"] call AUR_RemoteExecServer;
		};
		if (_unit != player) then {
			_unit enableSimulation false;
		};
		if (call AUR_Has_Addon_Animations_Installed) then {		
			if ([_unit] call AUR_Current_Weapon_Type_Selected == "HANDGUN") then {
				if (local _unit) then {
					_unit switchMove "AUR_01_Idle_Pistol";
					_unit setVariable ["AUR_animationMove", "AUR_01_Idle_Pistol_No_Actions", true];
				} else {
					_unit setVariable ["AUR_animationMove", "AUR_01_Idle_Pistol_No_Actions"];			
				};
			} else {
				if (local _unit) then {
					_unit switchMove "AUR_01_Idle";
					_unit setVariable ["AUR_animationMove", "AUR_01_Idle_No_Actions", true];
				} else {
					_unit setVariable ["AUR_animationMove", "AUR_01_Idle_No_Actions"];
				};
			};
			if !(local _unit) then {		// Temp work around to avoid seeing other player as standing		
				_unit switchMove "AUR_01_Idle_No_Actions";
				sleep 1;
				_unit switchMove "AUR_01_Idle_No_Actions";
				sleep 1;
				_unit switchMove "AUR_01_Idle_No_Actions";
				sleep 1;
				_unit switchMove "AUR_01_Idle_No_Actions";
			};
		} else {
			if (local _unit) then {
				_unit switchMove "HubSittingChairC_idle1";
				_unit setVariable ["AUR_animationMove", "HubSittingChairC_idle1", true];
			} else {
				_unit setVariable ["AUR_animationMove", "HubSittingChairC_idle1"];		
			};
		};
		private _animationEventHandler = -1;
		if (local _unit) then {
			_animationEventHandler = _unit addEventHandler ["AnimChanged", {
				params ["_unit", "_animation"];
				if (call AUR_Has_Addon_Animations_Installed) then {
					if ((toLower _animation) find "aur_" < 0) then {
						if ([_unit] call AUR_Current_Weapon_Type_Selected == "HANDGUN") then {
							_unit switchMove "AUR_01_Aim_Pistol";
							_unit setVariable ["AUR_animationMove", "AUR_01_Aim_Pistol_No_Actions", true];
						} else {
							_unit switchMove "AUR_01_Aim";
							_unit setVariable ["AUR_animationMove", "AUR_01_Aim_No_Actions", true];
						};
					} else {
						if (toLower _animation == "aur_01_aim") then {
							_unit setVariable ["AUR_animationMove", "AUR_01_Aim_No_Actions", true];
						};
						if (toLower _animation == "aur_01_idle") then {
							_unit setVariable ["AUR_animationMove", "AUR_01_Idle_No_Actions", true];
						};
						if (toLower _animation == "aur_01_aim_pistol") then {
							_unit setVariable ["AUR_animationMove", "AUR_01_Aim_Pistol_No_Actions", true];
						};
						if (toLower _animation == "aur_01_idle_pistol") then {
							_unit setVariable ["AUR_animationMove", "AUR_01_Idle_Pistol_No_Actions", true];
						};
					};
				} else {
					_unit switchMove "HubSittingChairC_idle1";
					_unit setVariable ["AUR_animationMove", "HubSittingChairC_idle1", true];
				};
			}];
		};
		
		if (!local _unit) then {
			[_unit] spawn {
				params ["_unit"];
				private ["_currentState", "_newState"];
				while {_unit getVariable ["AUR_isRappelling", false]} do {
					_currentState = toLower animationState _unit;
					_newState = toLower (_unit getVariable ["AUR_animationMove", ""]);
					if !(call AUR_Has_Addon_Animations_Installed) then {
						_newState = "HubSittingChairC_idle1";
					};
					if (_currentState != _newState) then {
						_unit switchMove _newState;
						_unit switchGesture "";
						sleep 1;
						_unit switchMove _newState;
						_unit switchGesture "";
					};
					sleep 0.1;
				};			
			};
		};
		
		waitUntil {!(_unit getVariable ["AUR_isRappelling", false])};
		
		if (_animationEventHandler != -1) then {
			_unit removeEventHandler ["AnimChanged", _animationEventHandler];
		};
		
		_unit switchMove "";	
		_unit enableSimulation true;
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_Hint = {
		params ["_msg", ["_isSuccess", true]];
		if (!isNil "ExileClient_gui_notification_event_addNotification") then {
			if (_isSuccess) then {
				["Success", [_msg]] call ExileClient_gui_notification_event_addNotification; 
			} else {
				["Whoops", [_msg]] call ExileClient_gui_notification_event_addNotification; 
			};
		} else {
			hint _msg;
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Hide_Object_Global = {
		params ["_obj"];
		if (_obj isKindOf "Land_Can_V2_F" || _obj isKindOf "B_static_AA_F" || _obj isKindOf "ACE_O_T_SpottingScope") then {
			hideObjectGlobal _obj;
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Add_Player_Actions = {
		params ["_player"];
		[_player] call AUR_Change_Player_Action;
		_player addAction [localize "STR_AUR_RAPPEL_AI", { 
			[player] call AUR_Rappel_AI_Units_Action;
		}, nil, 0, false, true, "", "[player] call AUR_Rappel_AI_Units_Action_Check"];
		_player addAction [localize "STR_AUR_CLIMB_TO", { 
			[player] call AUR_Rappel_Climb_To_Top_Action;
		}, nil, 0, false, true, "", "[player] call AUR_Rappel_Climb_To_Top_Action_Check"];
		_player addAction [localize "STR_AUR_RAPPEL_DETACH", { 
			[player] call AUR_Rappel_Detach_Action;
		}, nil, 0, false, true, "", "[player] call AUR_Rappel_Detach_Action_Check"];
		_player addEventHandler ["Respawn", {
			player setVariable ["AUR_actionsLoaded", false];
		}];
		if (isNil{_player getVariable "AUR_rappelAImutex"}) then {_player setVariable ["AUR_rappelAImutex", time + AUR_aiRappelCheckInterval]};  // help var to have less load while checking for AI units
		if (isNil{_player getVariable "AUR_rappelAImutexLastCheck"}) then  {_player setVariable ["AUR_rappelAImutexLastCheck", false]};  		// help var to have less load while checking for AI units
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	AUR_Change_Player_Action = {		// will be executed, if checking / unchecking 'Rope Actions Take Time' in CBA menu
		params ["_player"];
		private ["_actionID"];
		if (!isNil {_player getVariable "AUR_rappelRappelActionID"}) then {
			_actionID = _player getVariable "AUR_rappelRappelActionID";
			_player removeAction _actionID;
		};
		if (AUR_advancedRappellingNewAction) then {
			_actionID = [_player,
			localize "STR_AUR_RAPPEL_SELF",
			"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_connect_ca.paa",
			"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_connect_ca.paa",
			"[player] call AUR_Rappel_Action_Check",
			"[player] call AUR_Rappel_Action_Check",
			{},
			{},
			{[player] spawn AUR_Rappel_Action;},
			{},
			nil,
			round AUR_advancedRappellingNewActionTime,
			0,
			false,
			false] call BIS_fnc_holdActionAdd;
		} else {
			_actionID = _player addAction [localize "STR_AUR_RAPPEL_SELF", { 
				[player] call AUR_Rappel_Action;
			}, nil, 0, false, true, "", "[player] call AUR_Rappel_Action_Check"];
		};
		_player setVariable ["AUR_rappelRappelActionID", _actionID, false];
		// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
		if (!isNil {_player getVariable "AUR_rappelAttachActionID"}) then {
			_actionID = _player getVariable "AUR_rappelAttachActionID";
			_player removeAction _actionID;
		};
		if (AUR_advancedRappellingNewAction) then {
			_actionID = [
				_player,
				localize "STR_AUR_RAPPEL_ATTACH",
				"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_connect_ca.paa",
				"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_connect_ca.paa",
				"[player] call AUR_Rappel_Attach_Action_Check",
				"[player] call AUR_Rappel_Attach_Action_Check",
				{},
				{},
				{[player, vehicle player] spawn AUR_Rappel_Attach_Action;},
				{},
				nil,
				round AUR_advancedRappellingNewActionTime,
				0,
				false,
				false
			] call BIS_fnc_holdActionAdd;
		} else {
			_actionID = _player addAction [localize "STR_AUR_RAPPEL_ATTACH", { 
				[player] call AUR_Rappel_Attach_Action;
			}, nil, 0, false, true, "", "[player] call AUR_Rappel_Attach_Action_Check"];
		};
		_player setVariable ["AUR_rappelAttachActionID", _actionID, false];
		// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
		if (!isNil {_player getVariable "AUR_detachRopeActionID"}) then {
			_actionID = _player getVariable "AUR_detachRopeActionID";
			_player removeAction _actionID;
		};
		if (AUR_advancedRappellingNewAction) then {
			_actionID = [_player,
			localize "STR_AUR_DETACH_ROPE",
			"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_connect_ca.paa",
			"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_connect_ca.paa",
			"[player] call AUR_Detach_Rope_Action_Check",
			"[player] call AUR_Detach_Rope_Action_Check",
			{},
			{},
			{[player] spawn AUR_Detach_Rope_Action;},
			{},
			nil,
			round AUR_advancedRappellingNewActionTime,
			0,
			false,
			false] call BIS_fnc_holdActionAdd;
		} else {
			_actionID = _player addAction [localize "STR_AUR_DETACH_ROPE", { 
				[player] call AUR_Detach_Rope_Action;
			}, nil, 0, false, true, "", "[player] call AUR_Detach_Rope_Action_Check"];
		};
		_player setVariable ["AUR_detachRopeActionID", _actionID, false];
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	if (!isDedicated) then {
		[] spawn {
			while {true} do {
				if (!isNull player && isPlayer player) then {
					if !(player getVariable ["AUR_actionsLoaded", false]) then {
						[player] call AUR_Add_Player_Actions;
						player setVariable ["AUR_actionsLoaded", true];
					};
				};
				sleep 5;
			};
		};
	};

	AUR_RemoteExec = {
		params ["_params", "_functionName", "_target", ["_isCall", false]];
		if (!isNil "ExileClient_system_network_send") then {
			["AdvancedUrbanRappellingRemoteExecClient", [_params, _functionName, _target, _isCall]] call ExileClient_system_network_send;
		} else {
			if (_isCall) then {
				_params remoteExecCall [_functionName, _target];
			} else {
				_params remoteExec [_functionName, _target];
			};
		};
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	// AUR_RemoteExecServer = {
		// params ["_params", "_functionName", ["_isCall", false]];
		// if (!isNil "ExileClient_system_network_send") then {
			// ["AdvancedUrbanRappellingRemoteExecServer", [_params, _functionName, _isCall]] call ExileClient_system_network_send;
		// } else {
			// if (_isCall) then {
				// _params remoteExecCall [_functionName, 2];
			// } else {
				// _params remoteExec [_functionName, 2];
			// };
		// };
	// };	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	AUR_RemoteExecServer = {
		params ["_params", "_functionName", ["_isCall", false]];
		if (isNil "ExileClient_system_network_send") exitWith {
			if (_isCall) exitWith {_params remoteExecCall [_functionName, 2]};
			_params remoteExec [_functionName, 2];
		};
		["AdvancedUrbanRappellingRemoteExecServer", [_params, _functionName, _isCall]] call ExileClient_system_network_send;
	};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	if (isServer) then {	// Adds support for exile network calls (Only used when running exile) 
		AUR_SUPPORTED_REMOTEEXECSERVER_FUNCTIONS = ["AUR_Enable_Rappelling_Animation_Global", "AUR_Hide_Object_Global", "AUR_Play_Rappelling_Sounds_Global"];
		ExileServer_AdvancedUrbanRappelling_network_AdvancedUrbanRappellingRemoteExecServer = {
			params ["_sessionId", "_messageParameters", ["_isCall", false]];
			_messageParameters params ["_params", "_functionName"];
			if (_functionName in AUR_SUPPORTED_REMOTEEXECSERVER_FUNCTIONS) then {
				if (_isCall) then {
					_params call (missionNamespace getVariable [_functionName, {}]);
				} else {
					_params spawn (missionNamespace getVariable [_functionName, {}]);
				};
			};
		};
		
		AUR_SUPPORTED_REMOTEEXECCLIENT_FUNCTIONS = ["AUR_Hint"];
		ExileServer_AdvancedUrbanRappelling_network_AdvancedUrbanRappellingRemoteExecClient = {
			params ["_sessionId", "_messageParameters"];
			_messageParameters params ["_params", "_functionName", "_target", ["_isCall", false]];
			if (_functionName in AUR_SUPPORTED_REMOTEEXECCLIENT_FUNCTIONS) then {
				if (_isCall) then {
					_params remoteExecCall [_functionName, _target];
				} else {
					_params remoteExec [_functionName, _target];
				};
			};
		};	
	};

	AUR_rappellingRopes = [																												// ropes and their lengths defined as valid rappel ropes [name of rope item, length in m]
		["AUR_Rappel_Rope_10", 	10],
		["ACE_rope12", 			12],
		["ACE_rope15", 			15],
		["ACE_rope18", 			18],
		["AUR_Rappel_Rope_20", 	20],
		["ACE_rope27", 			27],
		["AUR_Rappel_Rope_30", 	30],
		["ACE_rope36", 			36],
		["AUR_Rappel_Rope_50", 	50],
		["AUR_Rappel_Rope_70", 	70]
	];
	if (isNil "Aur_advancedRappellingItemsNeeded") then {Aur_advancedRappellingItemsNeeded 			= 0};								// rappel items are: 0 - not needed; 1 - only ropes are needed; 2 - harness and ropes are needed
	if (isNil "AUR_advancedRappellingRopesHandling") then {AUR_advancedRappellingRopesHandling 		= 0};								// ropes handling: 0 - always kept in inventory; 1 - ropes are left at start position; 2 - ropes are persistent
	if (isNil "AUR_advancedRappellingVelocity") then {AUR_advancedRappellingVelocity 					= 1};								// rappelling velocity (m/s)
	if (isNil "AUR_advancedRappellingNewAction") then {AUR_advancedRappellingNewAction 				= false};							// ropes actions: true - actions take time; false - actions are instantaneous
	if (isNil "AUR_advancedRappellingNewActionTime") then {AUR_advancedRappellingNewActionTime 		= 3};								// time neede for rope actions (s)
	AUR_aiRappelCheckInterval = 2;																											// interval in seconds between AI rappel checks. Performance increases with higher values, but will cause a 'lag' on appearing / disappearing player action menu entry.
	AUR_minimalRappelHeight = 4;																											// minimal height in meters, a unit has to be above ground, for rappel action to be available
	diag_log "Advanced Urban Rappelling Loaded";
};	// - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

publicVariable "AUR_Advanced_Urban_Rappelling_Install";
[] call AUR_Advanced_Urban_Rappelling_Install;
remoteExecCall ["AUR_Advanced_Urban_Rappelling_Install", -2, true];																			// Install Advanced Urban Rappelling on all clients (plus JIP)
