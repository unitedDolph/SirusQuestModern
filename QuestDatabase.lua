local A = SirusQuestModern

-- Confirmed standalone seed catalog (Classic/WotLK starter quests + Sirus Neverest x3 Norderon custom quests).
-- Each objective row: { leaderboardKind, {creatureIDs}, countKillsBoolean }.
local catalog = {
    [7] = {{"monster", {6}, true}, finisher = 197},
    [15] = {{"monster", {257}, true}, finisher = 197},
    [18] = {{"item", {38}}, finisher = 823},
    [21] = {{"monster", {80}, true}, finisher = 197},
    [33] = {{"item", {69, 299}}, finisher = 196},
    [170] = {{"monster", {707}, true}, {"monster", {724}, true}, finisher = 713},
    [179] = {{"item", {706}}, finisher = 658},
    [380] = {{"monster", {1504}, true}, {"monster", {1505}, true}, finisher = 1570},
    [456] = {{"monster", {1984}, true}, {"monster", {1985}, true}, finisher = 2079},
    [750] = {{"item", {2961}}, finisher = 2980},
    [783] = {finisher = 197},
    [788] = {{"monster", {3098}, true}, finisher = 3143},
    [789] = {{"item", {3124, 3281}}, finisher = 3143},
    [790] = {{"item", {3281}}, finisher = 3287},
    [4641] = {finisher = 3143},
    [8325] = {{"monster", {15274}, true}, finisher = 15278},
    [3904] = {{"item", {}, false, {175704}}, finisher = 8256},
    -- Confirmed in the Sirus client quest/creature caches & Sirus Norderon (AreaID 10278, MapID 954).
    [26050] = {finisher = 75000},
    [26051] = {{"monster", {75074}}, finisher = 75000},
    [26054] = {{"monster", {75073}, true}, finisher = 75000},
}

-- Representative creature spawns in GetCurrentMapAreaID() space, percent x/y.
local spawns = {
    [6] = {31, 48.9, 36.4}, [38] = {31, 51.6, 41.2}, [80] = {31, 47.8, 31.6}, [257] = {31, 49.2, 35.3},
    [69] = {31, 45.9, 40.3}, [299] = {31, 45.6, 43.8}, [196] = {31, 48.9, 40.2}, [823] = {31, 48.2, 42.9},
    [197] = {31, 48.9, 41.6}, [8256] = {31, 50.7, 39.3}, [658] = {28, 29.9, 71.2}, [706] = {28, 28.8, 74.0}, [707] = {28, 32.4, 74.5},
    [724] = {28, 31.6, 73.7}, [713] = {28, 29.7, 71.3}, [1504] = {21, 27.8, 57.0}, [1505] = {21, 24.0, 60.6},
    [1570] = {21, 32.2, 66.0}, [1984] = {42, 59.6, 41.2}, [1985] = {42, 59.2, 39.4}, [2079] = {42, 58.7, 44.3},
    [2961] = {10, 44.9, 91.8}, [2980] = {10, 44.9, 77.1}, [3098] = {5, 42.0, 61.2}, [3124] = {5, 45.8, 60.1},
    [3143] = {5, 42.1, 68.3}, [3281] = {5, 40.5, 66.8}, [3287] = {5, 40.6, 62.6},
    [15274] = {463, 37.4, 24.8}, [15278] = {463, 38.0, 21.0},
    -- Sirus custom Norderon spawns (MapID 954):
    [75000] = {954, 51.2, 31.5}, [75073] = {954, 53.9, 30.8}, [75074] = {954, 51.8, 31.2},
}

-- Representative static GameObject spawns: { {mapID, xPct, yPct}, ... }
local objectSpawns = {
    [175704] = {{31, 54.5, 49.4}, {31, 55.7, 47.6}, {31, 57.0, 48.5}},
}

-- Extracted from Sirus 3.3.5a DBFilesClient\WorldMapArea.dbc (widthYards, heightYards by GetCurrentMapAreaID).
A.MapSizes = {
    [5]={5287.5,3525}, [10]={5137.5,3425}, [12]={10133.3,6756.25}, [14]={36799.8,24533.2}, [15]={40741.2,27149.7}, [16]={2800,1866.67},
    [17]={3600,2400}, [18]={2487.5,1658.33}, [20]={3350,2233.33}, [21]={4518.75,3012.5}, [22]={4200,2800}, [23]={4300,2866.67},
    [24]={4031.25,2687.5}, [25]={3200,2133.33}, [27]={3850,2566.67}, [28]={4925,3283.33}, [29]={2231.25,1487.5}, [30]={2929.17,1952.08},
    [31]={3470.83,2314.58}, [33]={2500,1666.67}, [35]={2700,1800}, [36]={2758.33,1839.58}, [37]={2170.83,1447.92}, [38]={6381.25,4254.17},
    [39]={2293.75,1529.17}, [40]={3500,2333.33}, [41]={4135.42,2756.25}, [42]={5091.67,3393.75}, [43]={6550,4366.67}, [44]={5766.67,3843.75},
    [62]={4400,2933.33}, [82]={4883.33,3256.25}, [102]={4495.83,2997.92}, [122]={6950,4633.33}, [142]={5250,3500}, [162]={6900,4600},
    [182]={5070.83,3381.25}, [183]={5750,3833.33}, [202]={3700,2466.67}, [242]={2308.33,1539.58}, [262]={3483.33,2322.92}, [282]={7100,4733.33},
    [302]={1737.5,1158.33}, [322]={1402.6,935.42}, [342]={790.63,527.6}, [363]={1043.75,695.83}, [382]={1058.33,705.73}, [383]={959.38,640.1},
    [402]={4237.5,2825}, [444]={1145.83,764.58}, [462]={1756.25,1170.83}, [463]={4925,3283.33}, [464]={3300,2200}, [465]={4070.83,2714.58},
    [466]={5164.58,3443.75}, [467]={17464.1,11642.7}, [468]={5027.08,3352.08}, [472]={1056.77,704.69}, [474]={5500,3666.67}, [476]={5425,3616.67},
    [477]={3262.5,2175}, [478]={5525,3683.33}, [479]={5400,3600}, [480]={5575,3716.67}, [481]={1211.46,806.77}, [482]={1306.25,870.83},
    [483]={2270.83,1514.58}, [486]={17751.4,11834.3}, [487]={5764.58,3843.75}, [489]={5608.33,3739.58}, [491]={5250,3500}, [492]={6045.83,4031.25},
    [493]={6270.83,4181.25}, [494]={4356.25,2904.17}, [496]={7112.5,4741.67}, [497]={4993.75,3329.17}, [500]={3327.08,2218.75}, [502]={2975,1983.33},
    [503]={3162.5,2108.33}, [511]={2722.92,1814.58}, [513]={1743.75,1162.5}, [522]={1825,1216.67}, [523]={972.92,647.92}, [525]={6550,4366.67},
    [526]={3400,2266.67}, [527]={3400,2266.67}, [528]={3400,2266.67}, [529]={2600,1733.33}, [530]={3287.5,2191.67}, [531]={1143.75,762.5},
    [532]={1162.5,775}, [533]={2600,1733.33}, [534]={1072.92,714.58}, [535]={627.08,418.75}, [536]={1856.25,1237.5}, [537]={383.33,256.25},
    [541]={2650,1766.67}, [542]={3677.08,2452.08}, [543]={2600,1733.33}, [544]={2600,1733.33}, [602]={11400,7600}, [603]={1533.33,1022.92},
    [604]={13000,8666.67}, [605]={12200,8133.33}, [610]={752.08,502.08}, [611]={2079.75,1376.94}, [681]={738.86,492.58}, [719]={483.12,322.08},
    [750]={936.48,624.32}, [845]={1087.5,725}, [846]={2331.25,1554.17}, [847]={906.25,604.17}, [848]={783.33,522.92}, [849]={658.33,437.5},
    [850]={547.92,364.58}, [861]={915.51,610.34}, [862]={1575,1050}, [863]={1575,1050}, [864]={2500,1666.67}, [865]={525,350},
    [866]={556,370.67}, [867]={1268.75,845.83}, [868]={1599,1067}, [870]={2500,1666.67}, [872]={1383.33,922.92}, [875]={378.15,252.1},
    [878]={1264.8,843.2}, [882]={2512.5,1675}, [886]={3400,2266.67}, [887]={5000,3333.33}, [888]={709.05,472.7}, [889]={736.45,490.96},
    [890]={619.98,413.32}, [891]={1800,1200}, [892]={4200,2800}, [893]={3400,2266.67}, [894]={977.56,651.71}, [898]={4399.72,2933.15},
    [900]={3999.75,2666.5}, [904]={7999.5,5333}, [905]={12200,8133.33}, [907]={733.62,491.25}, [908]={3999.75,2666.5}, [909]={2399.85,1599.9},
    [910]={720,479.7}, [911]={720,479.7}, [912]={800,533}, [913]={800,533}, [914]={470.03,470.08}, [915]={5599.65,3733.1},
    [916]={1302.08,868.75}, [917]={839.58,560.42}, [918]={1599.9,1066.6}, [919]={1364.88,911.05}, [920]={3199.8,2133.2}, [921]={2933.15,1955.43},
    [922]={4266.4,2844.26}, [923]={3199.8,2133.2}, [924]={1599.9,1066.6}, [925]={2399.85,1599.9}, [926]={5000,3333.33}, [927]={345.84,231.25},
    [928]={689.58,460.42}, [929]={506.25,337.5}, [930]={1162.5,775}, [931]={512.5,341.67}, [932]={2133.33,2133.33}, [933]={1214.58,810.42},
    [934]={712.5,475}, [935]={760.02,506.68}, [936]={255,170}, [937]={204.99,136.66}, [938]={567.77,381.06}, [939]={320.19,213.46},
    [940]={612.7,408.46}, [941]={703.3,468.87}, [942]={2079.08,1384.87}, [943]={324.9,215.27}, [944]={376.48,246.85}, [945]={430.22,288.77},
    [946]={2325.89,1860.19}, [948]={1066.6,619.57}, [949]={3999.75,2666.5}, [950]={1199.93,799.95}, [951]={3199.8,2133.2}, [952]={3199.8,2133.2},
    [953]={2399.85,1599.9}, [954]={5333,3551.78}, [955]={585,390}, [956]={1759.89,1173.26}, [957]={799.95,533.3}, [958]={1756.25,1170.83},
    [959]={2666.5,1777.67}, [960]={1145.83,764.58}, [961]={2270.83,1514.58}, [962]={4799.9,3199.8}, [963]={1600,1067}, [964]={3306.46,2243},
    [965]={2130.04,1418.8}, [966]={4399.72,2933.15}, [967]={3999.75,2666.5}, [968]={3999.75,2666.5}, [969]={1123.32,4266.4}, [970]={2325.89,1860.19},
    [971]={3306.46,2243}, [972]={5599.65,3733.1}, [973]={5599.65,3733.1}, [975]={3999.75,2666.5}, [976]={3198.8,3198.8}, [977]={3198.8,3198.8},
    [978]={799.95,533.3}, [979]={5333,3551.78}, [980]={5333,3551.78}, [981]={4799.9,3199.8}, [982]={799.95,533.3}, [983]={617,413},
    [984]={3381.25,2254.16}, [985]={1083.33,722.92}, [986]={3122.91,2081.25}, [987]={1008.33,672.92}, [988]={1145.83,764.58}, [989]={1756.25,1170.83},
    [990]={1083.33,722.92}, [992]={3381.25,2254.16}, [993]={3381.25,2254.16}, [994]={1315,926}, [995]={2325.89,1860.19}, [996]={3198.8,3198.8},
    [997]={5562.5,3708.33}, [998]={1599,1067}, [999]={5562.5,3708.33},
}

A.AreaToMapID = {
    [1]=28, [3]=18, [4]=20, [8]=39, [10]=35, [11]=41, [12]=31, [14]=5,
    [15]=142, [16]=182, [17]=12, [25]=934, [28]=23, [33]=38, [36]=16, [38]=36,
    [40]=40, [41]=33, [44]=37, [45]=17, [46]=30, [47]=27, [51]=29, [65]=489,
    [66]=497, [67]=496, [85]=21, [130]=22, [139]=24, [141]=42, [148]=43, [206]=524,
    [209]=892, [210]=493, [215]=10, [267]=25, [331]=44, [357]=122, [361]=183, [394]=491,
    [400]=62, [405]=102, [406]=82, [440]=162, [490]=202, [491]=889, [493]=242, [495]=492,
    [616]=870, [618]=282, [717]=875, [718]=750, [719]=874, [721]=876, [722]=888, [796]=937,
    [1176]=872, [1196]=525, [1337]=877, [1377]=262, [1477]=688, [1497]=383, [1519]=302, [1537]=342,
    [1581]=887, [1583]=883, [1584]=881, [1637]=322, [1638]=363, [1657]=382, [1977]=965, [2017]=893,
    [2057]=891, [2100]=885, [2159]=719, [2257]=947, [2366]=845, [2367]=846, [2437]=681, [2557]=880,
    [2597]=402, [2677]=886, [2717]=878, [2817]=511, [3277]=444, [3358]=462, [3428]=894, [3429]=882,
    [3430]=463, [3433]=464, [3456]=536, [3457]=868, [3483]=466, [3487]=481, [3518]=478, [3519]=479,
    [3520]=474, [3521]=468, [3522]=476, [3523]=480, [3524]=465, [3525]=477, [3537]=487, [3557]=472,
    [3562]=849, [3606]=864, [3607]=863, [3703]=482, [3711]=494, [3713]=836, [3714]=844, [3715]=838,
    [3716]=837, [3717]=839, [3789]=835, [3790]=723, [3791]=834, [3792]=843, [3805]=867, [3820]=483,
    [3836]=866, [3845]=862, [3847]=840, [3848]=842, [3849]=841, [3923]=865, [3959]=848, [4075]=847,
    [4080]=500, [4100]=522, [4131]=850, [4196]=535, [4197]=502, [4228]=529, [4264]=527, [4265]=521,
    [4272]=526, [4273]=530, [4277]=534, [4298]=503, [4384]=513, [4395]=505, [4415]=537, [4416]=531,
    [4493]=532, [4494]=523, [4500]=528, [4603]=533, [4710]=541, [4722]=544, [4723]=543, [4742]=542,
    [4809]=602, [4812]=605, [4813]=603, [4820]=604, [4987]=610, [4991]=998, [4992]=897, [5003]=611,
    [5004]=907, [5005]=914, [5031]=933, [5449]=916, [5684]=925, [6051]=917, [6126]=861, [6129]=927,
    [6130]=928, [6131]=929, [6132]=930, [6133]=931, [10000]=898, [10050]=900, [10076]=908, [10078]=975,
    [10100]=956, [10101]=909, [10125]=950, [10128]=921, [10138]=923, [10156]=948, [10158]=924, [10163]=922,
    [10186]=949, [10210]=952, [10217]=951, [10232]=910, [10233]=911, [10234]=912, [10235]=913, [10236]=959,
    [10262]=946, [10263]=995, [10278]=954, [10279]=978, [10299]=915, [10304]=972, [10314]=973, [10333]=919,
    [10336]=918, [10353]=932, [10358]=935, [10359]=936, [10360]=890, [10361]=941, [10362]=939, [10363]=940,
    [10379]=942, [10392]=953, [10401]=957, [10402]=955, [10403]=963, [10409]=958, [10423]=960, [10428]=961,
    [10466]=964, [10496]=976, [10498]=977, [10499]=980, [10500]=981, [10501]=982, [10507]=983, [10581]=991,
    [16593]=997, [50424]=984, [50533]=996, [50534]=994, [99999]=943, [999999]=944, [9999999]=945,
}

A.MapExtentsByTexture = {
    ["AhnQiraj"]={977.56,651.71}, ["Ahnkahet"]={972.92,647.92}, ["Alterac"]={2800,1866.67}, ["AlteracValley"]={4237.5,2825},
    ["Andrakkis"]={3306.46,2243}, ["Arathi"]={3600,2400}, ["ArathiBasin"]={1756.25,1170.83}, ["Ashenvale"]={5766.67,3843.75},
    ["Aszhara"]={5070.83,3381.25}, ["Azeroth"]={40741.2,27149.7}, ["AzjolNerub"]={1072.92,714.58}, ["AzuremystIsle"]={4070.83,2714.58},
    ["Badlands"]={2487.5,1658.33}, ["Barrens"]={10133.3,6756.25}, ["Battleground01"]={2079.75,1376.94}, ["BlackTemple"]={783.33,522.92},
    ["BlackwingLair"]={3400,2266.67}, ["BladesEdgeMountains"]={5425,3616.67}, ["BlastedLands"]={3350,2233.33}, ["BloodmystIsle"]={3262.5,2175},
    ["BoreanTundra"]={5764.58,3843.75}, ["BronzeSanctuary"]={2399.85,1599.9}, ["BurningSteppes"]={2929.17,1952.08}, ["ClassicMountHyjal"]={2500,1666.67},
    ["CoTHillsbradFoothills"]={2331.25,1554.17}, ["CoTMountHyjal"]={2500,1666.67}, ["CoTStratholme"]={1825,1216.67}, ["CoTTheBlackMorass"]={1087.5,725},
    ["CoilfangReservoir"]={1575,1050}, ["CrystalsongForest"]={2722.92,1814.58}, ["Darkshore"]={6550,4366.67}, ["Darnassis"]={1058.33,705.73},
    ["DeadwindPass"]={2500,1666.67}, ["Desolace"]={4495.83,2997.92}, ["Dragonblight"]={5608.33,3739.58}, ["DrakTharonKeep"]={627.08,418.75},
    ["DunMorogh"]={4925,3283.33}, ["Durotar"]={5287.5,3525}, ["Duskwood"]={2700,1800}, ["Dustwallow"]={5250,3500},
    ["EasternPlaguelands"]={4031.25,2687.5}, ["Eldranil"]={799.95,533.3}, ["Elwynn"]={3470.83,2314.58}, ["EversongWoods"]={4925,3283.33},
    ["ExilesReachShipAlliance"]={3381.25,2254.16}, ["ExilesReachShipHorde"]={3381.25,2254.16}, ["Expansion01"]={17464.1,11642.7}, ["FacelessBrotherhood1"]={324.9,215.27},
    ["FacelessBrotherhood2"]={376.48,246.85}, ["FacelessBrotherhood3"]={430.22,288.77}, ["Felwood"]={5750,3833.33}, ["Felyard"]={7999.5,5333},
    ["FelyardAlh"]={3199.8,2133.2}, ["FelyardChashaProklyatih"]={1599.9,1066.6}, ["FelyardDlanHodira"]={3199.8,2133.2}, ["FelyardHaustlund"]={3199.8,2133.2},
    ["FelyardLesVelikanov"]={2933.15,1955.43}, ["FelyardLunar"]={2666.5,1777.67}, ["FelyardOgnenniHolm"]={1066.6,619.57}, ["FelyardOskvernenniKrai"]={3999.75,2666.5},
    ["FelyardPokoiGrolana"]={2399.85,1599.9}, ["FelyardTronheim"]={1199.93,799.95}, ["FelyardYarnvid"]={4266.4,2844.26}, ["Feralas"]={6950,4633.33},
    ["Ghostlands"]={3300,2200}, ["GilneasCity"]={1759.89,1173.26}, ["GilneasMain"]={4799.9,3199.8}, ["GilneasSilverpineForest"]={2399.85,1599.9},
    ["GrizzlyHills"]={5250,3500}, ["GruulsLair"]={525,350}, ["Guildhouse_v1_alliance"]={720,479.7}, ["Guildhouse_v1_horde"]={800,533},
    ["Guildhouse_v2_alliance"]={720,479.7}, ["Guildhouse_v2_horde"]={800,533}, ["Gundrak"]={1143.75,762.5}, ["HallsofLightning"]={3400,2266.67},
    ["HallsofReflection"]={13000,8666.67}, ["Hellfire"]={5164.58,3443.75}, ["HellfireRamparts"]={658.33,437.5}, ["Hilsbrad"]={3200,2133.33},
    ["Hinterlands"]={3850,2566.67}, ["HowlingFjord"]={6045.83,4031.25}, ["HrothgarsLanding"]={3677.08,2452.08}, ["IcecrownCitadel"]={12200,8133.33},
    ["IcecrownGlacier"]={6270.83,4181.25}, ["Ironforge"]={790.63,527.6}, ["IsleofConquest"]={2650,1766.67}, ["Kalimdor"]={36799.8,24533.2},
    ["Karazhan"]={1599,1067}, ["LakeWintergrasp"]={2975,1983.33}, ["LochModan"]={2758.33,1839.58}, ["LostIsland"]={4399.72,2933.15},
    ["MagistersTerrace"]={547.92,364.58}, ["MagtheridonsLair"]={556,370.67}, ["MangroveIsland"]={3999.75,2666.5}, ["MinigameGeneric"]={799.95,533.3},
    ["MoltenCore"]={1264.8,843.2}, ["Moonglade"]={2308.33,1539.58}, ["Mulgore"]={5137.5,3425}, ["Nagrand"]={5525,3683.33},
    ["Naxxramas"]={1856.25,1237.5}, ["Netherstorm"]={5575,3716.67}, ["NetherstormArena"]={2270.83,1514.58}, ["Nexus80"]={2600,1733.33},
    ["Norderon"]={5333,3551.78}, ["NorderonRuins"]={1315,926}, ["Northrend"]={17751.4,11834.3}, ["Ogrimmar"]={1402.6,935.42},
    ["OnyxiasLair"]={483.12,322.08}, ["PRIME"]={1364.88,911.05}, ["PitofSaron"]={1533.33,1022.92}, ["Ragefire"]={738.86,492.58},
    ["RazorfenDowns"]={709.05,472.7}, ["RazorfenKraul"]={736.45,490.96}, ["Redridge"]={2170.83,1447.92}, ["RisingDepths"]={3999.75,2666.5},
    ["RuinsofAhnQiraj"]={2512.5,1675}, ["STVDiamondMineBG"]={915.51,610.34}, ["ScarletEnclave"]={3162.5,2108.33}, ["ScarletMonastery1"]={619.98,413.32},
    ["ScarletMonastery2"]={320.19,213.46}, ["ScarletMonastery3"]={612.7,408.46}, ["ScarletMonastery4"]={703.3,468.87}, ["Scholomance"]={1800,1200},
    ["SearingGorge"]={2231.25,1487.5}, ["ShadowfangKeep"]={4200,2800}, ["ShadowmoonValley"]={5500,3666.67}, ["ShattrathCity"]={1306.25,870.83},
    ["SholazarBasin"]={4356.25,2904.17}, ["Silithus"]={3483.33,2322.92}, ["SilvermoonCity"]={1211.46,806.77}, ["Silverpine"]={4200,2800},
    ["SnowmanShow"]={2133.33,2133.33}, ["StonetalonMountains"]={4883.33,3256.25}, ["Stormwind"]={1737.5,1158.33}, ["StrandoftheAncients"]={1743.75,1162.5},
    ["Stranglethorn"]={6381.25,4254.17}, ["Stratholme"]={3400,2266.67}, ["Sunwell"]={3327.08,2218.75}, ["SunwellPlateau"]={906.25,604.17},
    ["SwampOfSorrows"]={2293.75,1529.17}, ["Tanaris"]={6900,4600}, ["TelAbim"]={5599.65,3733.1}, ["Teldrassil"]={5091.67,3393.75},
    ["TempestKeep"]={1575,1050}, ["TempleCity"]={1599.9,1066.6}, ["TerokkarForest"]={5400,3600}, ["TheArgentColiseum"]={2600,1733.33},
    ["TheDeadmines"]={5000,3333.33}, ["TheExodar"]={1056.77,704.69}, ["TheEyeofEternity"]={3400,2266.67}, ["TheForgeofSouls"]={11400,7600},
    ["TheObsidianSanctum"]={1162.5,775}, ["TheRubySanctum"]={752.08,502.08}, ["TheStockade"]={378.15,252.1}, ["TheStormPeaks"]={7112.5,4741.67},
    ["ThousandNeedles"]={4400,2933.33}, ["ThunderBluff"]={1043.75,695.83}, ["Tirisfal"]={4518.75,3012.5}, ["TolGarod"]={2325.89,1860.19},
    ["TolGarodJail"]={585,390}, ["TwinPeaks"]={1214.58,810.42}, ["TwistingNether"]={2079.08,1384.87}, ["Ulduar"]={3287.5,2191.67},
    ["Ulduar77"]={3400,2266.67}, ["Undercity"]={959.38,640.1}, ["UngoroCrater"]={3700,2466.67}, ["UtgardePinnacle"]={6550,4366.67},
    ["VIP"]={733.62,491.25}, ["VIP-PRIME"]={3199.8,2133.2}, ["VaultofArchavon2"]={2600,1733.33}, ["VentureBayArena"]={617,413},
    ["VioletHold"]={383.33,256.25}, ["WailingCaverns"]={936.48,624.32}, ["WarsongGulch"]={1145.83,764.58}, ["WesternPlaguelands"]={4300,2866.67},
    ["Westfall"]={3500,2333.33}, ["Wetlands"]={4135.42,2756.25}, ["Winterspring"]={7100,4733.33}, ["Zangarmarsh"]={5027.08,3352.08},
    ["ZephrasIsle"]={5562.5,3708.33}, ["Zort"]={470.03,470.08}, ["ZulAman"]={1268.75,845.83}, ["ZulDrak"]={4993.75,3329.17},
    ["ZulFarrak"]={1383.33,922.92}, ["ZulGurub"]={2130.04,1418.8}, ["alteracblitz"]={1600,1067}, ["arathibasinupdate"]={1756.25,1170.83},
    ["arathibasinwinter"]={1756.25,1170.83}, ["ashran"]={3122.91,2081.25}, ["azeritebg"]={1008.33,672.92}, ["blackrockmountain1"]={712.5,475},
    ["blackrockmountain2"]={255,170}, ["blackrockmountain3"]={760.02,506.68}, ["blastedworld"]={1162.5,775}, ["bloodyworld"]={512.5,341.67},
    ["fireworld"]={345.84,231.25}, ["forestworld"]={689.58,460.42}, ["frostworld"]={506.25,337.5}, ["gilneasbattleground2"]={1302.08,868.75},
    ["goldrush"]={1083.33,722.92}, ["goldrush_updated"]={1083.33,722.92}, ["npe"]={3381.25,2254.16}, ["scarletmonasteryentrance"]={204.99,136.66},
    ["templeofkotmogu"]={839.58,560.42}, ["wailingcavernsentrance"]={567.77,381.06}, ["warsonggulchupdate"]={1145.83,764.58},
}

local db, zones, pf
function A:PrepareQuestDatabase()
    if QuestieLoader and type(QuestieLoader.ImportModule) == "function" then
        local okDB, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
        if okDB and type(qdb) == "table" then db = qdb end
        local okZ, zdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "ZoneDB")
        if okZ and type(zdb) == "table" then zones = zdb end
    end
    if type(pfDB) == "table" and type(pfDB.quests) == "table" and type(pfDB.quests.data) == "table" then
        pf = pfDB
    else
        pf = nil
    end
end

function A:GetDatabaseSources()
    local list = {"SirusDBC+Catalog"}
    if db then list[#list + 1] = "QuestieDB" end
    if pf then list[#list + 1] = "pfDB" end
    return table.concat(list, ", ")
end

local function query(method, id, field)
    if db and type(db[method]) == "function" then
        local ok, value = pcall(db[method], id, field)
        if ok then return value end
    end
end

local creatureQuery, objectQuery = "QueryNPCSingle", "QueryObjectSingle"
local categories = {"monster", "object", "item"}

function A:ResolveObjectives(quest)
    local seed = catalog[quest.id]
    if seed then
        if #seed == #quest.objectives then
            for i, row in ipairs(seed) do
                local obj = quest.objectives[i]
                if row[1] == obj.kind then
                    obj.npcs, obj.countKills = row[2], row[3]
                    if type(row[4]) == "table" then obj.objects = row[4] end
                end
            end
            return
        elseif #seed == 0 then
            return
        end
    end
    local rows = query("QueryQuestSingle", quest.id, "objectives")
    if type(rows) == "table" then
        -- Questie groups objectives by type and preserves order inside each group.
        for category, kind in ipairs(categories) do
            local sources = rows[category]
            if type(sources) == "table" then
                local indices = {}
                for i, obj in ipairs(quest.objectives) do
                    if obj.kind == kind then indices[#indices + 1] = i end
                end
                if #indices == #sources then
                    for j, row in ipairs(sources) do
                        local id = type(row) == "table" and tonumber(row[1])
                        local obj = quest.objectives[indices[j]]
                        if id and id > 0 then
                            if kind == "monster" then
                                obj.npcs = {id}
                                obj.countKills = not row[2] or row[2] == ""
                            elseif kind == "object" then
                                obj.objects = {id}
                            else
                                obj.npcs = query("QueryItemSingle", id, "npcDrops")
                                obj.objects = query("QueryItemSingle", id, "objectDrops")
                            end
                        end
                    end
                end
            end
        end
        return
    end
    -- Optional runtime bridge for pfQuest-sirus if installed by user.
    local pfQuest = pf and pf.quests.data[quest.id]
    if type(pfQuest) == "table" and type(pfQuest.obj) == "table" then
        if #quest.objectives == 1 then
            local obj = quest.objectives[1]
            if obj.kind == "monster" and type(pfQuest.obj.U) == "table" and #pfQuest.obj.U == 1 then
                obj.npcs = {pfQuest.obj.U[1]}
                obj.countKills = true
            elseif obj.kind == "object" and type(pfQuest.obj.O) == "table" and #pfQuest.obj.O > 0 then
                obj.objects = pfQuest.obj.O
            elseif obj.kind == "item" and type(pfQuest.obj.I) == "table" and #pfQuest.obj.I == 1 and pf.items and pf.items.data then
                local itemData = pf.items.data[pfQuest.obj.I[1]]
                if itemData and type(itemData.U) == "table" then
                    local drops = {}
                    for npcID in pairs(itemData.U) do
                        if type(npcID) == "number" then drops[#drops + 1] = npcID end
                    end
                    if #drops > 0 then obj.npcs = drops end
                end
                if itemData and type(itemData.O) == "table" then
                    local objs = {}
                    for goID in pairs(itemData.O) do
                        if type(goID) == "number" then objs[#objs + 1] = goID end
                    end
                    if #objs > 0 then obj.objects = objs end
                end
            end
        end
    end
end

local function resolveAreaMap(area)
    if zones and zones.GetUiMapIdByAreaId and QuestieCompat and QuestieCompat.UiMapData then
        local uiMap = zones:GetUiMapIdByAreaId(area)
        local map = uiMap and QuestieCompat.UiMapData[uiMap]
        if map and type(map.mapID) == "number" and map.mapType == 3 then
            return math.floor(map.mapID), map[1], map[2]
        end
    end
    local mapID = A.AreaToMapID[area]
    if mapID then
        local size = A.MapSizes[mapID]
        return mapID, size and size[1], size and size[2]
    end
end

local function addPoints(points, ids, method, kind, label)
    if type(ids) ~= "table" then return end
    for _, id in ipairs(ids) do
        local previous = #points
        local locations = query(method, id, "spawns")
        if type(locations) == "table" then
            for area, coords in pairs(locations) do
                local mapID, wYards, hYards = resolveAreaMap(area)
                if mapID and type(coords) == "table" then
                    for i = 1, #coords, math.max(1, math.ceil(#coords / 12)) do
                        local xy = coords[i]
                        if type(xy) == "table" and type(xy[1]) == "number" and type(xy[2]) == "number"
                            and xy[1] > 0 and xy[1] < 100 and xy[2] > 0 and xy[2] < 100 then
                            points[#points + 1] = {map = mapID, floor = 0,
                                x = xy[1] / 100, y = xy[2] / 100, kind = kind, label = label,
                                static = (method == objectQuery) or nil,
                                widthYards = wYards, heightYards = hYards}
                        end
                    end
                end
            end
        end
        if previous == #points and method == objectQuery and pf and pf.objects and pf.objects.data then
            local odata = pf.objects.data[id]
            if odata and type(odata.coords) == "table" then
                for i = 1, #odata.coords, math.max(1, math.ceil(#odata.coords / 12)) do
                    local c = odata.coords[i]
                    if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" then
                        local mapID, wYards, hYards = resolveAreaMap(c[3])
                        if mapID and c[1] > 0 and c[1] < 100 and c[2] > 0 and c[2] < 100 then
                            points[#points + 1] = {map = mapID, floor = 0,
                                x = c[1] / 100, y = c[2] / 100, kind = kind, label = label, static = true,
                                widthYards = wYards, heightYards = hYards}
                        end
                    end
                end
            end
        end
        local spawn = method == creatureQuery and (spawns[id] or (A.db and A.db.learnedSpawns and A.db.learnedSpawns[id]))
        if previous == #points and spawn then
            local size = A.MapSizes[spawn[1]]
            points[#points + 1] = {map = spawn[1], floor = 0, x = spawn[2] / 100,
                y = spawn[3] / 100, kind = kind, label = label,
                widthYards = size and size[1], heightYards = size and size[2]}
        end
        if previous == #points and method == objectQuery and objectSpawns[id] then
            for _, os in ipairs(objectSpawns[id]) do
                local size = A.MapSizes[os[1]]
                points[#points + 1] = {map = os[1], floor = 0, x = os[2] / 100,
                    y = os[3] / 100, kind = "object", label = label, static = true,
                    widthYards = size and size[1], heightYards = size and size[2]}
            end
        end
    end
end

function A:GetPoints(questID)
    local quest = self.byID and self.byID[questID]
    if not quest or quest.failed then return {} end
    if quest.points then return quest.points end
    local points = {}
    if quest.complete or (catalog[questID] and #catalog[questID] == 0 and #quest.objectives == 0) then
        local finishers = query("QueryQuestSingle", questID, "finishedBy")
        if type(finishers) == "table" then
            addPoints(points, finishers[1], creatureQuery, "npc", quest.title)
            addPoints(points, finishers[2], objectQuery, "object", quest.title)
        end
        if #points == 0 and catalog[questID] and catalog[questID].finisher then
            addPoints(points, {catalog[questID].finisher}, creatureQuery, "npc", quest.title)
        end
    else
        for _, obj in ipairs(quest.objectives) do
            if not obj.done then
                addPoints(points, obj.npcs, creatureQuery, "mob", obj.text)
                addPoints(points, obj.objects, objectQuery, "object", obj.text)
            end
        end
        local learnedObjs = self.db and self.db.learnedObjects and self.db.learnedObjects[questID]
        if type(learnedObjs) == "table" then
            for _, entry in ipairs(learnedObjs) do
                local objIdx = entry.objIndex
                local obj = objIdx and quest.objectives[objIdx]
                if not obj or not obj.done then
                    local size = (entry.floor or 0) == 0 and A.MapSizes[entry.map]
                    points[#points + 1] = {
                        map = entry.map,
                        floor = entry.floor or 0,
                        x = entry.x / 100,
                        y = entry.y / 100,
                        kind = "object",
                        static = true,
                        label = entry.name or (obj and obj.text) or quest.title,
                        widthYards = size and size[1],
                        heightYards = size and size[2],
                    }
                end
            end
        end
    end
    quest.points = points
    return points
end

-- Built-in Questie-style Available Quests & Quest Hubs catalog by GetCurrentMapAreaID()
-- Format per entry: { questID, questLevel, minLevel, faction ("A"/"H"/nil), xPct, yPct, titleRu, giverRu, isDaily }
local availableQuestsByMap = {
    -- Sirus Custom Zones (Norderon 954, Gilneas 956/962, Lost Island 898, Tel'Abim 972, Tol'Garod 946, Quel'Danas 500, Dalaran 505)
    [954] = {
        { 26050, 2, 1, "A", 51.2, 31.5, "Призыв к оружию в Нордероне", "Хранитель Таэдрис", false },
        { 26051, 3, 1, "A", 51.2, 31.5, "Усмирение духов леса", "Хранитель Таэдрис", false },
        { 26054, 3, 1, "A", 51.2, 31.5, "Естественные враги", "Следопыт Аэлин", false },
        { 26060, 5, 3, "A", 48.4, 36.2, "Тень над руинами", "Часовой Лираэль", false },
        { 26072, 8, 5, "A", 44.6, 42.8, "Очищение источников", "Жрица Элуны Селана", false },
        { 26085, 11, 8, "A", 39.5, 51.4, "Защита шпиля Рассвета", "Лорд Вальдрен", false },
    },
    [962] = {
        { 26110, 2, 1, "A", 58.6, 48.2, "Оборона торговой площади", "Принц Лиам Седогрив", false },
        { 26115, 5, 3, "A", 54.2, 53.8, "Ночной вой за стеной", "Лорд Годфри", false },
        { 26128, 9, 6, "A", 46.8, 61.4, "Спасение выживших в Дубраве", "Генн Седогрив", false },
    },
    [898] = {
        { 26201, 2, 1, nil, 49.5, 62.0, "Крушение у берегов острова", "Старший механик Гизмо", false },
        { 26208, 5, 3, nil, 52.8, 49.4, "Припасы из обломков", "Торговец Скрудж", false },
        { 26219, 9, 6, nil, 45.2, 37.6, "Секреты вулканической пещеры", "Барон Ревилгаз", false },
    },
    [972] = {
        { 26305, 3, 1, nil, 53.4, 58.2, "Тропическая угроза Тель'Абима", "Старейшина Зулани", false },
        { 26314, 7, 4, nil, 47.8, 44.6, "Золотые банановые рощи", "Торговец Рашид", false },
    },
    [946] = {
        { 27001, 80, 80, "A", 58.4, 52.6, "Контракты Тол'Гарода: Зачистка", "Вербовщик Альянса", true },
        { 27002, 80, 80, "A", 59.1, 51.8, "Патрулирование тюремного блока", "Капитан Авангарда", true },
        { 27011, 80, 80, "H", 41.8, 47.4, "Контракты Тол'Гарода: Натиск", "Воевода Кор'крона", true },
        { 27012, 80, 80, "H", 42.5, 48.2, "Подавление бунта узников", "Тёмный следопыт Вера", true },
        { 27020, 80, 80, nil, 50.2, 38.6, "Охота на элитных стражей", "Искатель реликвий", true },
    },
    [500] = {
        { 11532, 70, 70, nil, 47.4, 30.6, "Отвлечь внимание на Берегу Зелёных Жабр", "Капитан Терис Рассветное Пламя", true },
        { 11537, 70, 70, nil, 47.8, 35.2, "Битва должна продолжаться", "Предвестник Инууро", true },
        { 11546, 70, 70, nil, 50.4, 38.8, "Открытие портала Расколотого Солнца", "Экзарх Насуун", true },
        { 11547, 70, 70, nil, 48.5, 40.2, "Знай свою линию крови", "Магистр Иластар", true },
    },
    [505] = {
        { 28001, 80, 80, nil, 49.8, 48.2, "Испытание Чести / Поставки Джулии", "Джулия (У Фонтана)", true },
        { 28002, 80, 80, nil, 49.4, 48.6, "Охота на Великих Чудовищ", "Лили (У Фонтана)", true },
        { 28003, 80, 80, nil, 50.2, 48.0, "Приключения новичка и Категории", "Сирус (У Фонтана)", false },
        { 13245, 80, 78, nil, 29.8, 75.6, "Время действовать (Героическое подземелье)", "Верховный маг Лан'далок", true },
    },
    -- Classic Starter & Leveling Zones
    [31] = { -- Elwynn Forest
        { 783,  1, 1, "A", 48.2, 42.9, "Угроза изнутри", "Заместитель Уиллем", false },
        { 7,    2, 1, "A", 48.9, 41.6, "Зачистка лагеря кобольдов", "Маршал Макбрайд", false },
        { 33,   2, 1, "A", 48.9, 40.2, "Волки за границей", "Иган Пелфрей", false },
        { 15,   3, 2, "A", 48.9, 41.6, "Разведка на Эхо-кряже", "Маршал Макбрайд", false },
        { 18,   4, 2, "A", 48.2, 42.9, "Братство Справедливости", "Заместитель Уиллем", false },
        { 21,   5, 3, "A", 48.9, 41.6, "Схватка на Эхо-кряже", "Маршал Макбрайд", false },
        { 60,   6, 5, "A", 42.1, 65.9, "Свечи кобольдов", "Уильям Пестл", false },
        { 47,   7, 5, "A", 42.1, 67.3, "Обмен золотой пыли", "Реми Два Разреза", false },
        { 3904, 5, 4, "A", 50.7, 39.3, "Урожай Милли", "Милли Олсворт", false },
        { 11,  10, 7, "A", 24.2, 74.5, "Награда за гноллов Речной Лапы", "Заместитель Райнер", false },
    },
    [40] = { -- Westfall
        { 64,  12,  9, "A", 59.9, 19.4, "Забытая фамильная реликвия", "Фермер хмуробров", false },
        { 36,  12,  9, "A", 59.9, 19.4, "Рагу Западного Края", "Сальма Сальдин", false },
        { 12,  14, 11, "A", 56.3, 47.5, "Народное ополчение", "Гриан Камнегрив", false },
        { 102, 15, 11, "A", 56.3, 47.5, "Патрулирование Западного Края", "Капитан Данувин", false },
    },
    [37] = { -- Redridge
        { 244, 16, 14, "A", 15.3, 71.5, "Нашествие гноллов", "Стражник Паркер", false },
        { 125, 16, 14, "A", 32.1, 48.6, "Потерянные инструменты", "Верховный смотритель Осборн", false },
        { 20,  21, 17, "A", 30.0, 44.5, "Угроза Чёрной горы", "Маршал Маррис", false },
    },
    [35] = { -- Duskwood
        { 163, 20, 18, "A", 75.8, 45.3, "Холм Воронов", "Элейн Каревин", false },
        { 56,  23, 19, "A", 73.6, 46.9, "Ночной Дозор", "Командир Алтея Чёрное Дерево", false },
        { 95,  24, 20, "A", 73.9, 44.5, "Месть Свена", "Клерк Дальтри", false },
    },
    [28] = { -- Dun Morogh
        { 179,  1, 1, "A", 29.9, 71.2, "Гномьи хлопоты", "Стен Сталевар", false },
        { 170,  2, 1, "A", 29.7, 71.3, "Новая угроза", "Балирик Ледобород", false },
        { 317,  6, 5, "A", 47.2, 52.2, "Запасы для реактивного парового танка", "Пилот Бellowfiz", false },
        { 313,  9, 6, "A", 46.8, 52.4, "Ледяное логово", "Рудра Амберстил", false },
    },
    [36] = { -- Loch Modan
        { 224, 12, 10, "A", 33.9, 50.9, "В защиту королевских земель", "Альпинист Кобблфлинт", false },
        { 416, 13, 10, "A", 34.8, 49.3, "Ловля крыс", "Горный пехотинец Кадрелл", false },
        { 267, 14, 11, "A", 24.7, 18.4, "Угроза троггов", "Капитан Ругк", false },
    },
    [42] = { -- Teldrassil
        { 456,  1, 1, "A", 58.7, 44.3, "Равновесие природы", "Консерватор Ильталайн", false },
        { 458,  3, 1, "A", 57.9, 45.1, "Защитница леса", "Меларит", false },
        { 488,  6, 4, "A", 60.9, 68.5, "Поручения Зенна", "Зенн Грязнокопыт", false },
        { 487,  8, 5, "A", 56.1, 57.7, "Дорога в Дарнас", "Лунная жрица Амара", false },
    },
    [5] = { -- Durotar
        { 4641, 1, 1, "H", 42.1, 68.3, "Твоё место в мире", "Калтанк", false },
        { 788,  2, 1, "H", 42.1, 68.3, "Острые клыки", "Горонек", false },
        { 789,  3, 1, "H", 42.1, 68.3, "Жало скорпида", "Горонек", false },
        { 790,  4, 2, "H", 40.6, 62.6, "Саркот", "Хана'зуа", false },
        { 784,  6, 4, "H", 51.9, 43.5, "Разбить предателей", "Газток", false },
        { 834,  9, 6, "H", 52.0, 43.4, "Ветры в пустыне", "Резлак", false },
    },
    [10] = { -- Mulgore
        { 747,  1, 1, "H", 44.9, 77.1, "Охота начинается", "Вождь Соколиный Ветер", false },
        { 750,  3, 1, "H", 44.9, 77.1, "Охота продолжается", "Вождь Соколиный Ветер", false },
        { 745,  7, 5, "H", 47.5, 60.2, "Раздел земли", "Баин Кровавое Копыто", false },
    },
    [12] = { -- The Barrens
        { 871, 12,  9, "H", 52.2, 31.0, "Пресечь нападения иглогривов", "Торк", false },
        { 844, 13, 10, "H", 51.5, 30.8, "Угроза равнинных долгоногов", "Сергра Тёмный Шип", false },
        { 869, 15, 11, "H", 51.9, 30.3, "Воры ящеров", "Газрог", false },
        { 887, 16, 13, "H", 63.1, 37.2, "Флибустьеры Южных морей", "Газлоу", false },
    },
    [21] = { -- Tirisfal Glades
        { 363,  1, 1, "H", 30.2, 71.7, "Внезапное пробуждение", "Гробовщик Мордо", false },
        { 380,  3, 1, "H", 32.2, 66.0, "Паучья лощина", "Исполнитель Аррен", false },
        { 358,  7, 5, "H", 61.7, 52.3, "Расхитители могил", "Магистрат Севрен", false },
    },
    [463] = { -- Eversong Woods
        { 8325, 1, 1, "H", 38.0, 21.0, "Возвращение Солнечного Скитальца", "Магистр Эрона", false },
        { 8334, 3, 1, "H", 37.2, 18.9, "Агрессия", "Фонарщик Калион", false },
        { 8472, 7, 5, "H", 48.2, 46.0, "Неисправные магические стражи", "Магистр Джаренис", false },
    },
    [465] = { -- Azuremyst Isle
        { 9279, 1, 1, "A", 84.2, 43.0, "Вы выжили!", "Мегалон", false },
        { 9283, 3, 1, "A", 79.9, 47.1, "Спасение выживших!", "Залдуун", false },
        { 9506, 7, 5, "A", 48.4, 51.8, "Маленькое начало", "Адмирал Одесий", false },
    },
    [38] = { -- Stranglethorn Vale
        { 185, 31, 28, nil, 35.7, 10.8, "Охота на тигров", "Адженблад", false },
        { 190, 31, 28, nil, 35.6, 10.6, "Охота на пантер", "Сэр С. Дж. Эрнестуэй", false },
        { 194, 34, 30, nil, 35.6, 10.7, "Охота на ящеров", "Хеминг Эрнестуэй", false },
        { 606, 40, 36, nil, 27.1, 77.2, "Напугать Шаткого", "Красавчик Дункан", false },
    },
    [162] = { -- Tanaris
        { 1690, 43, 40, nil, 52.4, 28.5, "Разбойники Пустынных Скитальцев", "Главный инженер Насос", false },
        { 1707, 44, 40, nil, 52.4, 28.5, "Охотники за бурдюками с водой", "Стюард Времени", false },
    },
    -- Outland (TBC) Zones
    [466] = { -- Hellfire Peninsula
        { 10119, 58, 58, "A", 56.6, 66.7, "Через Тёмный портал", "Командир Дюрон", false },
        { 10141, 60, 58, "A", 54.7, 62.8, "Легион возрождён", "Данат Троллебой", false },
        { 10120, 58, 58, "H", 54.9, 36.0, "Прибытие в Запределье", "Воевода Дар'тун", false },
        { 10124, 60, 58, "H", 55.0, 36.0, "Передовой пост: Траллмар", "Назгрел", false },
    },
    [468] = { -- Zangarmarsh
        { 9777, 62, 60, nil, 78.5, 62.9, "Споры Фунгорры", "Лаурана Тала'сир", false },
        { 9802, 62, 60, nil, 79.1, 65.3, "Растения Зангартопи", "Лореанна", false },
    },
    [478] = { -- Nagrand
        { 9917, 65, 64, nil, 71.6, 40.5, "Охота на копытеней", "Гарольд Лейн", false },
        { 9854, 65, 64, nil, 71.6, 40.5, "Охота на ветрокрылов", "Шейдрек", false },
        { 9962, 66, 65, nil, 42.8, 20.7, "Кольцо Крови: Сломанный Палец", "Гургток", false },
    },
    -- Northrend (WotLK) Zones
    [487] = { -- Borean Tundra
        { 11672, 68, 68, "A", 58.9, 68.7, "Призыв к службе в Крепости Отваги", "Вербовщик Альянса", false },
        { 11791, 69, 68, "A", 57.7, 69.1, "Уведомить Арлоса", "Генерал Арлос", false },
        { 11632, 68, 68, "H", 41.4, 53.6, "Что приносит холодный ветер", "Адский Крик Гаррош", false },
        { 11585, 69, 68, "H", 43.3, 55.4, "Дозор Адского Крика", "Верховный правитель Саурфанг", false },
        { 11864, 70, 68, nil, 45.3, 33.4, "Заявление о намерениях (Д.Э.Г.О.Ж.)", "Архидруид Латорий", false },
    },
    [492] = { -- Howling Fjord
        { 11243, 68, 68, "A", 60.5, 61.1, "Если Валгард падёт...", "Защитник Моррисон", false },
        { 11270, 68, 68, "H", 78.6, 31.2, "Война есть ад", "Аптекарь Лисидон", false },
        { 11460, 70, 68, nil, 24.5, 57.8, "Доверие надо заслужить", "Хидарик", false },
    },
    [489] = { -- Dragonblight
        { 12065, 72, 71, "A", 77.1, 50.2, "Средоточие на берегу", "Образ архимага Модеры", false },
        { 11958, 72, 71, "H", 36.6, 46.5, "Ничто не пропадёт даром", "Властитель Агмар", false },
        { 12166, 73, 71, nil, 59.5, 54.6, "Жидкий огонь Элуны", "Стражница Кодра", false },
    },
    [491] = { -- Grizzly Hills
        { 12212, 74, 73, "A", 31.8, 59.4, "Пополнение запасов лагеря", "Дровосек Дрейк", false },
        { 12183, 74, 73, "H", 65.2, 47.4, "Подходящий облик", "Разведчик Воробьёв", false },
    },
    [497] = { -- Zul'Drak
        { 12501, 75, 74, nil, 14.0, 73.8, "Призыв к оружию у Серебряной заставы", "Командир Кунц", false },
        { 12932, 75, 74, nil, 48.1, 63.9, "Амфитеатр Страданий: Иггдрас!", "Гургток", false },
    },
    [494] = { -- Sholazar Basin
        { 12521, 76, 75, nil, 27.1, 58.6, "Где, во имя всего святого, Хеминг Эрнестуэй?", "Монте Маззлшот", false },
        { 12524, 76, 75, nil, 27.1, 58.7, "Приключение в компании Гранта", "Хеминг Эрнестуэй", false },
    },
    [496] = { -- The Storm Peaks
        { 12843, 77, 77, nil, 41.2, 86.1, "Они забрали наших мужчин!", "Гретхен Искрошип", false },
        { 12970, 78, 77, nil, 41.2, 86.1, "Встреча с Хьялти", "Торим / К-3", false },
    },
    [493] = { -- Icecrown
        { 13036, 78, 77, nil, 87.5, 75.8, "Честь превыше всего", "Верховный лорд Тирион Фордринг", false },
        { 13104, 79, 77, nil, 79.3, 72.8, "Ещё раз в пролом, герой", "Верховный лорд Тирион Фордринг", false },
    },
}

local externalAvailCache = {}

local function getPlayerFactionCode()
    if not UnitFactionGroup then return nil end
    local fac = UnitFactionGroup("player")
    if fac == "Alliance" then return "A" end
    if fac == "Horde" then return "H" end
    return nil
end

local function buildExternalAvailableForMap(mapID)
    if externalAvailCache[mapID] then return externalAvailCache[mapID] end
    local list = {}
    externalAvailCache[mapID] = list

    if db and type(db.QuestPointers) == "table" then
        for qid in pairs(db.QuestPointers) do
            if type(qid) == "number" then
                local started = query("QueryQuestSingle", qid, "startedBy")
                local npcs = type(started) == "table" and started[1]
                if type(npcs) == "table" and npcs[1] then
                    local npcID = npcs[1]
                    local sp = query(creatureQuery, npcID, "spawns")
                    if type(sp) == "table" then
                        for area, coords in pairs(sp) do
                            local resolvedMap = resolveAreaMap(area)
                            if resolvedMap == mapID and type(coords) == "table" and type(coords[1]) == "table" then
                                local name = query("QueryQuestSingle", qid, "name") or ("Задание #" .. qid)
                                local qLvl = tonumber(query("QueryQuestSingle", qid, "questLevel")) or 1
                                local minLvl = tonumber(query("QueryQuestSingle", qid, "requiredLevel")) or 1
                                local pre = query("QueryQuestSingle", qid, "preQuestSingle")
                                local giverName = query(creatureQuery, npcID, "name") or "Квестодатель"
                                list[#list + 1] = {
                                    id = qid,
                                    level = math.max(1, qLvl),
                                    minLevel = math.max(1, minLvl),
                                    x = coords[1][1],
                                    y = coords[1][2],
                                    title = name,
                                    giver = giverName,
                                    pre = type(pre) == "table" and pre[1] or nil,
                                }
                                break
                            end
                        end
                    end
                end
            end
        end
    elseif pf and pf.quests and pf.quests.data and pf.units and pf.units.data then
        for qid, qdata in pairs(pf.quests.data) do
            if type(qid) == "number" and type(qdata) == "table" and qdata.start and type(qdata.start.U) == "table" then
                local npcID = qdata.start.U[1]
                local udata = npcID and pf.units.data[npcID]
                if udata and type(udata.coords) == "table" then
                    for _, c in ipairs(udata.coords) do
                        if type(c) == "table" and resolveAreaMap(c[3]) == mapID then
                            local qLoc = pf.quests.loc and pf.quests.loc[qid]
                            local uLoc = pf.units.loc and pf.units.loc[npcID]
                            list[#list + 1] = {
                                id = qid,
                                level = tonumber(qdata.lvl) or 1,
                                minLevel = tonumber(qdata.min) or 1,
                                x = c[1],
                                y = c[2],
                                title = (type(qLoc) == "table" and qLoc.T) or ("Задание #" .. qid),
                                giver = uLoc or "Квестодатель",
                                pre = type(qdata.pre) == "table" and qdata.pre[1] or nil,
                            }
                            break
                        end
                    end
                end
            end
        end
    end
    return list
end

function A:GetAvailableQuests(mapID, floor)
    local out = {}
    if not mapID or mapID <= 0 or (floor and floor > 0) then return out end
    local pLevel = (UnitLevel and tonumber(UnitLevel("player"))) or 80
    local pFac = getPlayerFactionCode()
    local showAll = self.db and self.db.showAllAvailableLevels
    local seenIDs, seenTitles = {}, {}

    local function consider(qid, lvl, minLvl, fac, xPct, yPct, title, giver, isDaily, preQuest)
        if type(xPct) ~= "number" or type(yPct) ~= "number" or xPct <= 0 or xPct >= 100 or yPct <= 0 or yPct >= 100 then
            return
        end
        if fac and pFac and fac ~= pFac then return end
        if qid and qid > 0 then
            if seenIDs[qid] then return end
            if self.IsQuestCompletedOrActive and self:IsQuestCompletedOrActive(qid) then return end
        elseif title and self.byTitle and self.byTitle[title] then
            return
        end
        if preQuest and type(_G.IsQuestCompleted) == "function" then
            local okP, preDone = pcall(_G.IsQuestCompleted, preQuest)
            if okP and not preDone then return end
        end
        local reqMin = tonumber(minLvl) or 1
        local qLvl = tonumber(lvl) or reqMin
        if not showAll then
            if pLevel + 4 < reqMin then return end
            if not isDaily and pLevel - qLvl > 12 then return end
        end
        if qid and qid > 0 then seenIDs[qid] = true end
        if title then
            if seenTitles[title] and (not qid or qid == 0) then return end
            seenTitles[title] = true
        end
        out[#out + 1] = {
            id = qid or 0,
            level = qLvl,
            minLevel = reqMin,
            map = mapID,
            floor = 0,
            x = xPct / 100,
            y = yPct / 100,
            kind = "available",
            title = title or "Доступное задание",
            giver = giver or "Квестодатель",
            daily = isDaily and true or false,
            label = string.format("! %s (%s)", title or "Задание", giver or "NPC"),
        }
    end

    -- 1. Live-learned quest givers from player interactions in Sirus
    local learned = self.db and self.db.learnedAvailable and self.db.learnedAvailable[mapID]
    if type(learned) == "table" then
        for _, item in ipairs(learned) do
            consider(item.id, item.level, 1, nil, item.x, item.y, item.title, item.giver, item.daily, nil)
        end
    end

    -- 2. Built-in Sirus + Classic/TBC/WotLK Quest Hubs catalog
    local builtin = availableQuestsByMap[mapID]
    if builtin then
        for _, r in ipairs(builtin) do
            consider(r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9], nil)
        end
    end

    -- 3. Optional QuestieDB / pfDB runtime bridge if installed
    for _, ext in ipairs(buildExternalAvailableForMap(mapID)) do
        consider(ext.id, ext.level, ext.minLevel, nil, ext.x, ext.y, ext.title, ext.giver, false, ext.pre)
    end

    table.sort(out, function(a, b)
        if a.daily ~= b.daily then return a.daily end
        if a.level ~= b.level then return a.level < b.level end
        return (a.title or "") < (b.title or "")
    end)
    return out
end
