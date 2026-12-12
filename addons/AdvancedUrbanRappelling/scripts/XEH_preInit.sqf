[
	"Aur_advancedRappellingItemsNeeded",																			// internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"LIST",																											// setting type
	[localize "STR_AUR_NEEDED_FOR", localize "STR_AUR_NEEDED_FOR_TIP"],												// [setting name, tooltip]
	localize "STR_AUR_ADVANCED_RAPPELING_NAME", 																	// pretty name of the category where the setting can be found. Can be stringtable entry.
	[		
		[0, 1, 2], 																									// list setting return values
		[
			localize "STR_AUR_NONE", 
			localize "STR_AUR_ROPES_ONLY", 
			localize "STR_AUR_HARNESS_ROPE"
		], 																											// list setting choices
		0																											// list setting default choice
	],
	true																											// "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;
[
	"AUR_advancedRappellingRopesHandling",
	"LIST",
	[localize "STR_AUR_ROPES_HANDLING", localize "STR_AUR_ROPES_HANDLING_TIP"],	
	localize "STR_AUR_ADVANCED_RAPPELING_NAME", 
	[		
		[0, 1, 2],
		[
			localize "STR_AUR_ROPES_ALWAYS_INVENTORY", 
			localize "STR_AUR_ROPES_LEAVE", 
			localize "STR_AUR_ROPES_PERSISTENT"
		],
		0
	],
	true
] call CBA_fnc_addSetting;
[
	"AUR_advancedRappellingVelocity",
	"SLIDER",
	[localize "STR_ADVANCED_RAPPELING_VELOCITY", localize "STR_ADVANCED_RAPPELING_VELOCITY_TIP"],
	localize "STR_AUR_ADVANCED_RAPPELING_NAME",
	[0.5, 4, 1, 1],																									// [_min, _max, _default, _trailingDecimals]
	true
] call CBA_fnc_addSetting;
[
	"AUR_advancedRappellingNewAction", 
    "CHECKBOX",
	[localize "STR_AUR_NEW_ACTION", localize "STR_AUR_NEW_ACTION_TIP"],
	localize "STR_AUR_ADVANCED_RAPPELING_NAME",
	false,
	true,
	{[player] call AUR_Change_Player_Action}																		// code executed on setting change
] call CBA_fnc_addSetting;
[
	"AUR_advancedRappellingNewActionTime",
	"SLIDER",
	[localize "STR_AUR_NEW_ACTION_TIME", localize "STR_AUR_NEW_ACTION_TIME_TIP"],
	localize "STR_AUR_ADVANCED_RAPPELING_NAME",
	[1, 15, 3, 0],
	true,
	{[player] call AUR_Change_Player_Action}
] call CBA_fnc_addSetting;
[
	"AUR_showRappellingHint", 
    "CHECKBOX",
	[localize "STR_AUR_HINT_KEYS", localize "STR_AUR_HINT_KEYS_TIP"],
	localize "STR_AUR_ADVANCED_RAPPELING_NAME",
	false,
	true
] call CBA_fnc_addSetting;