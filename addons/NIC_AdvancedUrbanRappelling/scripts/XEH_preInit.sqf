[
	"AUR_ADVANCED_RAPPELING_ITEMS_NEEDED",																			// internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"LIST",																											// setting type
	[format[localize "STR_AUR_NEEDED_FOR"], format[localize "STR_AUR_NEEDED_FOR_TIP"]],								// [setting name, tooltip]
	format[localize "STR_AUR_ADVANCED_RAPPELING_NAME"], 															// pretty name of the category where the setting can be found. Can be stringtable entry.
	[		
		[0, 1, 2], 																									// list setting return values
		[
			format[localize "STR_AUR_NONE"], 
			format[localize "STR_AUR_ROPES_ONLY"], 
			format[localize "STR_AUR_HARNESS_ROPE"]
		], 																											// list setting choices
		0																											// list setting default choice
	],
	true																											// "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;
[
	"AUR_ADVANCED_RAPPELING_ROPES_HANDLING",
	"LIST",
	[format[localize "STR_AUR_ROPES_HANDLING"], format[localize "STR_AUR_ROPES_HANDLING_TIP"]],	
	format[localize "STR_AUR_ADVANCED_RAPPELING_NAME"], 
	[		
		[0, 1, 2],
		[
			format[localize "STR_AUR_ROPES_ALWAYS_INVENTORY"], 
			format[localize "STR_AUR_ROPES_LEAVE"], 
			format[localize "STR_AUR_ROPES_PERSISTENT"]
		],
		0
	],
	true
] call CBA_fnc_addSetting;
[
	"AUR_ADVANCED_RAPPELING_VELOCITY",
	"SLIDER",
	[format[localize "STR_ADVANCED_RAPPELING_VELOCITY"], format[localize "STR_ADVANCED_RAPPELING_VELOCITY_TIP"]],
	format[localize "STR_AUR_ADVANCED_RAPPELING_NAME"],
	[0.5, 4, 1, 1],																									// [_min, _max, _default, _trailingDecimals]
	true
] call CBA_fnc_addSetting;
[
	"AUR_ADVANCED_RAPPELING_NEW_ACTION", 
    "CHECKBOX",
	[format[localize "STR_AUR_NEW_ACTION"], format[localize "STR_AUR_NEW_ACTION_TIP"]],
	format[localize "STR_AUR_ADVANCED_RAPPELING_NAME"],
	false,
	true,
	{[player] call AUR_Change_Player_Action}																		// code executed on setting change
] call CBA_fnc_addSetting;
[
	"AUR_ADVANCED_RAPPELING_NEW_ACTION_TIME",
	"SLIDER",
	[format[localize "STR_AUR_NEW_ACTION_TIME"], format[localize "STR_AUR_NEW_ACTION_TIME_TIP"]],
	format[localize "STR_AUR_ADVANCED_RAPPELING_NAME"],
	[1, 15, 3, 0],
	true,
	{[player] call AUR_Change_Player_Action}
] call CBA_fnc_addSetting;