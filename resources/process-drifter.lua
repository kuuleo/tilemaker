-- Data processing based on openmaptiles.org schema
-- https://openmaptiles.org/schema/
-- Copyright (c) 2016, KlokanTech.com & OpenMapTiles contributors.
-- Used under CC-BY 4.0

--------
-- Alter these lines to control which languages are written for place/streetnames
--
-- Preferred language can be (for example) "en" for English, "de" for German, or nil to use OSM's name tag:
preferred_language = "en"
-- This is written into the following vector tile attribute (usually "name:latin"):
preferred_language_attribute = "name:latin"
-- If OSM's name tag differs, then write it into this attribute (usually "name_int"):
default_language_attribute = "name:latin"
-- Also write these languages if they differ - for example, { "de", "fr" }
additional_languages = {}
--------

-- Enter/exit Tilemaker
function init_function() end
function exit_function() end

-- Implement Sets in tables
function Set(list)
	local set = {}
	for _, l in ipairs(list) do
		set[l] = true
	end
	return set
end

-- Meters per pixel if tile is 256x256
ZRES5 = 4891.97
ZRES6 = 2445.98
ZRES7 = 1222.99
ZRES8 = 611.5
ZRES9 = 305.7
ZRES10 = 152.9
ZRES11 = 76.4
ZRES12 = 38.2
ZRES13 = 19.1

-- The height of one floor, in meters
BUILDING_FLOOR_HEIGHT = 3.66

-- Process node/way tags
aerodromeValues = Set({ "international", "public", "regional", "military", "private" })

-- Process node tags

node_keys = {
	"addr:housenumber",
	"aerialway",
	"aeroway",
	"amenity",
	"barrier",
	"highway",
	"historic",
	"leisure",
	"natural",
	"office",
	"place",
	"railway",
	"shop",
	"sport",
	"tourism",
	"waterway",
}
function node_function(node)
	-- Write 'aerodrome_label'
	local aeroway = Find("aeroway")
	if aeroway == "aerodrome" then
		Layer("aerodrome_label")
		SetNameAttributes(node)
		Attribute("iata", Find("iata"))
		SetEleAttributes(node)
		Attribute("icao", Find("icao"))

		local aerodrome_value = Find("aerodrome")
		local class
		if aerodromeValues[aerodrome_value] then
			class = aerodrome_value
		else
			class = "other"
		end
		Attribute("class", class)
	end
	-- Write 'housenumber'
	local housenumber = Find("addr:housenumber")
	if housenumber ~= "" then
		Layer("housenumber")
		Attribute("housenumber", housenumber)
	end

	-- Write 'place'
	-- note that OpenMapTiles has a rank for countries (1-3), states (1-6) and cities (1-10+);
	--   we could potentially approximate it for cities based on the population tag
	local place = Find("place")
	if place ~= "" then
		local rank = nil
		local mz = 13
		local pop = tonumber(Find("population")) or 0

		if place == "continent" then
			mz = 0
		elseif place == "country" then
			if pop > 50000000 then
				rank = 1
				mz = 1
			elseif pop > 20000000 then
				rank = 2
				mz = 2
			else
				rank = 3
				mz = 3
			end
		elseif place == "state" then
			mz = 4
		elseif place == "city" then
			mz = 5
		elseif place == "town" and pop > 8000 then
			mz = 7
		elseif place == "town" then
			mz = 8
		elseif place == "village" and pop > 2000 then
			mz = 9
		elseif place == "village" then
			mz = 10
		elseif place == "suburb" then
			mz = 11
		elseif place == "hamlet" then
			mz = 12
		elseif place == "neighbourhood" then
			mz = 13
		elseif place == "locality" then
			mz = 13
		end

		Layer("place")
		Attribute("class", place)
		MinZoom(mz)
		if rank then
			AttributeNumeric("rank", rank)
		end
		if place == "country" then
			Attribute("iso_a2", Find("ISO3166-1:alpha2"))
		end
		SetNameAttributes(node)
		SetMultilingualNames()
		return
	end

	-- Write 'poi'
	local rank, class, subclass = GetPOIRank()
	if rank then
		WritePOI(class, subclass, rank)
	end

	-- Write 'mountain_peak' and 'water_name'
	local natural = Find("natural")
	if natural == "peak" or natural == "volcano" then
		Layer("mountain_peak")
		SetEleAttributes(node)
		AttributeNumeric("rank", 1)
		Attribute("class", natural)
		SetNameAttributes(node)
		return
	end
	if natural == "bay" then
		Layer("water_name")
		SetNameAttributes(node)
		SetMultilingualNames()
		return
	end
	-- INSERT YOUR NEW OCEAN CODE HERE:
	local place = Find("place")
	if place == "ocean" or place == "sea" then
		Layer("water_name", false)
		SetNameAttributes(node) -- This automatically sets name:latin and other name fields!
		SetMultilingualNames()
		Attribute("class", place) -- Keeps the OMT schema standard class
		MinZoom(2)
		return
	end
end

-- Process way tags

majorRoadValues = Set({ "motorway", "trunk", "primary" })
mainRoadValues = Set({ "secondary", "motorway_link", "trunk_link", "primary_link", "secondary_link" })
midRoadValues = Set({ "tertiary", "tertiary_link" })
minorRoadValues = Set({ "unclassified", "residential", "road", "living_street" })
trackValues = Set({ "cycleway", "byway", "bridleway", "track" })
pathValues = Set({ "footway", "path", "steps", "pedestrian" })
linkValues = Set({ "motorway_link", "trunk_link", "primary_link", "secondary_link", "tertiary_link" })
constructionValues = Set({ "primary", "secondary", "tertiary", "motorway", "service", "trunk", "track" })

aerowayBuildings = Set({ "terminal", "gate", "tower" })
landuseKeys = Set({
	"school",
	"university",
	"kindergarten",
	"college",
	"library",
	"hospital",
	"railway",
	"cemetery",
	"military",
	"residential",
	"commercial",
	"industrial",
	"retail",
	"stadium",
	"pitch",
	"playground",
	"theme_park",
	"bus_station",
	"zoo",
})
landcoverKeys = {
	wood = "wood",
	forest = "wood",
	wetland = "wetland",
	beach = "sand",
	sand = "sand",
	farmland = "farmland",
	farm = "farmland",
	orchard = "farmland",
	vineyard = "farmland",
	plant_nursery = "farmland",
	glacier = "ice",
	ice_shelf = "ice",
	grassland = "grass",
	grass = "grass",
	meadow = "grass",
	allotments = "grass",
	park = "grass",
	village_green = "grass",
	recreation_ground = "grass",
	garden = "grass",
	golf_course = "grass",
}

-- POI key/value pairs: based on https://github.com/openmaptiles/openmaptiles/blob/master/layers/poi/mapping.yaml
poiTags = {
	aerialway = Set({ "station" }),
	amenity = Set({
		"arts_centre",
		"bank",
		"bar",
		"bbq",
		"bicycle_parking",
		"bicycle_rental",
		"biergarten",
		"bus_station",
		"cafe",
		"cinema",
		"clinic",
		"college",
		"community_centre",
		"courthouse",
		"dentist",
		"doctors",
		"embassy",
		"fast_food",
		"ferry_terminal",
		"fire_station",
		"food_court",
		"fuel",
		"grave_yard",
		"hospital",
		"ice_cream",
		"kindergarten",
		"library",
		"marketplace",
		"motorcycle_parking",
		"nightclub",
		"nursing_home",
		"parking",
		"pharmacy",
		"place_of_worship",
		"police",
		"post_box",
		"post_office",
		"prison",
		"pub",
		"public_building",
		"recycling",
		"restaurant",
		"school",
		"shelter",
		"swimming_pool",
		"taxi",
		"telephone",
		"theatre",
		"toilets",
		"townhall",
		"university",
		"veterinary",
		"waste_basket",
	}),
	barrier = Set({
		"bollard",
		"border_control",
		"cycle_barrier",
		"gate",
		"lift_gate",
		"sally_port",
		"stile",
		"toll_booth",
	}),
	building = Set({ "dormitory" }),
	highway = Set({ "bus_stop" }),
	historic = Set({ "monument", "castle", "ruins" }),
	landuse = Set({ "basin", "brownfield", "cemetery", "reservoir", "winter_sports" }),
	leisure = Set({
		"dog_park",
		"escape_game",
		"garden",
		"golf_course",
		"ice_rink",
		"hackerspace",
		"marina",
		"miniature_golf",
		"park",
		"pitch",
		"playground",
		"sports_centre",
		"stadium",
		"swimming_area",
		"swimming_pool",
		"water_park",
	}),
	railway = Set({ "halt", "station", "subway_entrance", "train_station_entrance", "tram_stop" }),
	shop = Set({
		"accessories",
		"alcohol",
		"antiques",
		"art",
		"bag",
		"bakery",
		"beauty",
		"bed",
		"beverages",
		"bicycle",
		"books",
		"boutique",
		"butcher",
		"camera",
		"car",
		"car_repair",
		"carpet",
		"charity",
		"chemist",
		"chocolate",
		"clothes",
		"coffee",
		"computer",
		"confectionery",
		"convenience",
		"copyshop",
		"cosmetics",
		"deli",
		"delicatessen",
		"department_store",
		"doityourself",
		"dry_cleaning",
		"electronics",
		"erotic",
		"fabric",
		"florist",
		"frozen_food",
		"furniture",
		"garden_centre",
		"general",
		"gift",
		"greengrocer",
		"hairdresser",
		"hardware",
		"hearing_aids",
		"hifi",
		"ice_cream",
		"interior_decoration",
		"jewelry",
		"kiosk",
		"lamps",
		"laundry",
		"mall",
		"massage",
		"mobile_phone",
		"motorcycle",
		"music",
		"musical_instrument",
		"newsagent",
		"optician",
		"outdoor",
		"perfume",
		"perfumery",
		"pet",
		"photo",
		"second_hand",
		"shoes",
		"sports",
		"stationery",
		"supermarket",
		"tailor",
		"tattoo",
		"ticket",
		"tobacco",
		"toys",
		"travel_agency",
		"video",
		"video_games",
		"watches",
		"weapons",
		"wholesale",
		"wine",
	}),
	sport = Set({
		"american_football",
		"archery",
		"athletics",
		"australian_football",
		"badminton",
		"baseball",
		"basketball",
		"beachvolleyball",
		"billiards",
		"bmx",
		"boules",
		"bowls",
		"boxing",
		"canadian_football",
		"canoe",
		"chess",
		"climbing",
		"climbing_adventure",
		"cricket",
		"cricket_nets",
		"croquet",
		"curling",
		"cycling",
		"disc_golf",
		"diving",
		"dog_racing",
		"equestrian",
		"fatsal",
		"field_hockey",
		"free_flying",
		"gaelic_games",
		"golf",
		"gymnastics",
		"handball",
		"hockey",
		"horse_racing",
		"horseshoes",
		"ice_hockey",
		"ice_stock",
		"judo",
		"karting",
		"korfball",
		"long_jump",
		"model_aerodrome",
		"motocross",
		"motor",
		"multi",
		"netball",
		"orienteering",
		"paddle_tennis",
		"paintball",
		"paragliding",
		"pelota",
		"racquet",
		"rc_car",
		"rowing",
		"rugby",
		"rugby_league",
		"rugby_union",
		"running",
		"sailing",
		"scuba_diving",
		"shooting",
		"shooting_range",
		"skateboard",
		"skating",
		"skiing",
		"soccer",
		"surfing",
		"swimming",
		"table_soccer",
		"table_tennis",
		"team_handball",
		"tennis",
		"toboggan",
		"volleyball",
		"water_ski",
		"yoga",
	}),
	tourism = Set({
		"alpine_hut",
		"aquarium",
		"artwork",
		"attraction",
		"bed_and_breakfast",
		"camp_site",
		"caravan_site",
		"chalet",
		"gallery",
		"guest_house",
		"hostel",
		"hotel",
		"information",
		"motel",
		"museum",
		"picnic_site",
		"theme_park",
		"viewpoint",
		"zoo",
	}),
	waterway = Set({ "dock" }),
}

-- POI "class" values: based on https://github.com/openmaptiles/openmaptiles/blob/master/layers/poi/poi.yaml
poiClasses = {
	townhall = "town_hall",
	public_building = "town_hall",
	courthouse = "town_hall",
	community_centre = "town_hall",
	golf = "golf",
	golf_course = "golf",
	miniature_golf = "golf",
	fast_food = "fast_food",
	food_court = "fast_food",
	park = "park",
	bbq = "park",
	bus_stop = "bus",
	bus_station = "bus",
	subway_entrance = "entrance",
	train_station_entrance = "entrance",
	camp_site = "campsite",
	caravan_site = "campsite",
	laundry = "laundry",
	dry_cleaning = "laundry",
	supermarket = "grocery",
	deli = "grocery",
	delicatessen = "grocery",
	department_store = "grocery",
	greengrocer = "grocery",
	marketplace = "grocery",
	books = "library",
	library = "library",
	university = "college",
	college = "college",
	hotel = "lodging",
	motel = "lodging",
	bed_and_breakfast = "lodging",
	guest_house = "lodging",
	hostel = "lodging",
	chalet = "lodging",
	alpine_hut = "lodging",
	dormitory = "lodging",
	chocolate = "ice_cream",
	confectionery = "ice_cream",
	post_box = "post",
	post_office = "post",
	cafe = "cafe",
	school = "school",
	kindergarten = "school",
	alcohol = "alcohol_shop",
	beverages = "alcohol_shop",
	wine = "alcohol_shop",
	bar = "bar",
	nightclub = "bar",
	marina = "harbor",
	dock = "harbor",
	car = "car",
	car_repair = "car",
	taxi = "car",
	hospital = "hospital",
	nursing_home = "hospital",
	clinic = "hospital",
	grave_yard = "cemetery",
	cemetery = "cemetery",
	attraction = "attraction",
	viewpoint = "attraction",
	biergarten = "beer",
	pub = "beer",
	music = "music",
	musical_instrument = "music",
	american_football = "stadium",
	stadium = "stadium",
	soccer = "stadium",
	art = "art_gallery",
	artwork = "art_gallery",
	gallery = "art_gallery",
	arts_centre = "art_gallery",
	bag = "clothing_store",
	clothes = "clothing_store",
	swimming_area = "swimming",
	swimming = "swimming",
	castle = "castle",
	ruins = "castle",
}
poiClassRanks = {
	hospital = 1,
	railway = 2,
	bus = 3,
	attraction = 4,
	harbor = 5,
	college = 6,
	school = 7,
	stadium = 8,
	zoo = 9,
	town_hall = 10,
	campsite = 11,
	cemetery = 12,
	park = 13,
	library = 14,
	police = 15,
	post = 16,
	golf = 17,
	shop = 18,
	grocery = 19,
	fast_food = 20,
	clothing_store = 21,
	bar = 22,
}
waterClasses = Set({ "river", "riverbank", "stream", "canal", "drain", "ditch", "dock" })
waterwayClasses = Set({ "stream", "river", "canal", "drain", "ditch" })

-- Scan relations for use in ways

function relation_scan_function(relation)
	local rel_type = Find("type")
	if rel_type == "boundary" and Find("boundary") == "administrative" then
		Accept()
	elseif rel_type == "route" and Find("route") == "road" then
		Accept()
	end
end

-- Process way tags

function way_function()
	local route = Find("route")
	local highway = Find("highway")
	local waterway = Find("waterway")
	local water = Find("water")
	local building = Find("building")
	local natural = Find("natural")
	local historic = Find("historic")
	local landuse = Find("landuse")
	local leisure = Find("leisure")
	local amenity = Find("amenity")
	local aeroway = Find("aeroway")
	local railway = Find("railway")
	local service = Find("service")
	local sport = Find("sport")
	local shop = Find("shop")
	local tourism = Find("tourism")
	local man_made = Find("man_made")
	local boundary = Find("boundary")
	local isClosed = IsClosed()
	local housenumber = Find("addr:housenumber")
	local write_name = false
	local construction = Find("construction")

	-- get water names to show
	if natural == "water" or waterway ~= "" then
		local name = Find("name")
		if name ~= "" then
			Layer("water_name", false)
			Attribute("name:latin", name)
			-- Allow names to appear much earlier (Zoom 9) instead of Zoom 14
			MinZoom(9)
		end
	end
	-- Miscellaneous preprocessing
	if Find("disused") == "yes" then
		return
	end
	if
		boundary ~= ""
		and Find("protection_title") == "National Forest"
		and Find("operator") == "United States Forest Service"
	then
		return
	end
	if highway == "proposed" then
		return
	end
	if aerowayBuildings[aeroway] then
		building = "yes"
		aeroway = ""
	end
	if landuse == "field" then
		landuse = "farmland"
	end
	if landuse == "meadow" and Find("meadow") == "agricultural" then
		landuse = "farmland"
	end

	-- Boundaries within relations
	local admin_level = 11
	local isBoundary = false
	while true do
		local rel = NextRelation()
		if not rel then
			break
		end
		isBoundary = true
		admin_level = math.min(admin_level, tonumber(FindInRelation("admin_level")) or 11)
	end

	-- Boundaries in ways
	if boundary == "administrative" then
		admin_level = math.min(admin_level, tonumber(Find("admin_level")) or 11)
		isBoundary = true
	end

	-- Administrative boundaries
	-- https://openmaptiles.org/schema/#boundary
	if isBoundary and not (Find("maritime") == "yes") then
		local mz = 0
		if admin_level >= 3 and admin_level < 5 then
			mz = 4
		elseif admin_level >= 5 and admin_level < 7 then
			mz = 8
		elseif admin_level == 7 then
			mz = 10
		elseif admin_level >= 8 then
			mz = 12
		end

		Layer("boundary")
		AttributeNumeric("admin_level", admin_level)
		MinZoom(mz)
		-- disputed status (0 or 1). some styles need to have the 0 to show it.
		local disputed = Find("disputed")
		if disputed == "yes" then
			AttributeNumeric("disputed", 1)
		else
			AttributeNumeric("disputed", 0)
		end
	end

	-- Roads ('transportation' and 'transportation_name', plus 'transportation_name_detail')
	if highway ~= "" then
		local access = Find("access")
		if access == "private" or access == "no" then
			return
		end

		local h = highway
		local minzoom = 99
		local layer = "transportation"
		if majorRoadValues[highway] then
			minzoom = 3
		end
		if highway == "trunk" then
			minzoom = 6
		elseif highway == "primary" then
			minzoom = 7
		end
		if mainRoadValues[highway] then
			minzoom = 9
		end
		if midRoadValues[highway] then
			minzoom = 11
		end
		if minorRoadValues[highway] then
			h = "minor"
			minzoom = 12
		end
		if trackValues[highway] then
			h = "track"
			minzoom = 14
		end
		if pathValues[highway] then
			h = "path"
			minzoom = 14
		end
		if h == "service" then
			minzoom = 12
		end

		-- Links (ramp)
		local ramp = false
		if linkValues[highway] then
			splitHighway = split(highway, "_")
			highway = splitHighway[1]
			h = highway
			ramp = true
			minzoom = 11
		end

		-- Construction
		if highway == "construction" then
			if constructionValues[construction] then
				h = construction .. "_construction"
				if construction ~= "service" and construction ~= "track" then
					minzoom = 11
				else
					minzoom = 12
				end
			else
				h = "minor_construction"
				minzoom = 14
			end
		end

		-- Write to layer
		if minzoom <= 14 then
			Layer(layer)
			MinZoom(minzoom)
			SetZOrder()
			Attribute("class", h)
			SetBrunnelAttributes()
			if ramp then
				AttributeNumeric("ramp", 1)
			end

			-- Service
			if highway == "service" and service ~= "" then
				Attribute("service", service)
			end

			local oneway = Find("oneway")
			if oneway == "yes" or oneway == "1" then
				AttributeNumeric("oneway", 1)
			end
			if oneway == "-1" then
				-- **** TODO
			end

			-- Write names & shields
			local ref = Find("ref")
			local net = Find("network")

			-- Check parent route=road relations if the way itself has no network tag
			if net == "" then
				while true do
					local rel = NextRelation()
					if not rel then
						break
					end
					local rel_net = FindInRelation("network")
					if rel_net ~= "" then
						net = rel_net
						if ref == "" then
							ref = FindInRelation("ref")
						end
						break
					end
				end
			end

			-- Below zoom 7, only emit shield features for numbered non-ramp motorways
			local write_name = true
			if minzoom < 7 and (highway ~= "motorway" or ramp or ref == "") then
				write_name = false
			end

			if write_name then
				if minzoom < 3 then
					minzoom = 3
				end
				if highway == "motorway" or highway == "trunk" then
					Layer("transportation_name")
					MinZoom(minzoom)
				elseif h == "minor" or h == "track" or h == "path" or h == "service" then
					Layer("transportation_name_detail")
					MinZoom(minzoom)
				else
					Layer("transportation_name_mid")
					MinZoom(minzoom)
				end

				-- Only attach full street names at zoom 8+ to keep low-zoom shield tiles tiny
				if minzoom >= 8 then
					SetNameAttributes()
					SetMultilingualNames()
				end

				Attribute("class", h)

				if net ~= "" then
					-- Keep US/CA/CN/MX/etc. with underscores (for shield_<net>_<len>), use hyphens for European/intl sprites
					local lower_net = net:lower()
					if lower_net:match("^(us|ca|cn|mx|kr|in|id|nz|tw|pk|co|ec|nl|pe|ve)[:%-]") then
						net = lower_net:gsub("[:%-]", "_")
						if net == "us_i" then
							net = "us_interstate"
						elseif net == "us_us" then
							net = "us_highway"
						end
					else
						net = lower_net:gsub("[:_]", "-")
						if net == "uk-motorway" then
							net = "gb-motorway"
						end
						if net == "uk-trunk" then
							net = "gb-trunk"
						end
						if net == "uk-primary" then
							net = "gb-primary"
						end
					end
				else
					-- Infer network from ref prefix when neither way nor relation has a network tag
					if ref:match("^I[ %-]") then
						net = "us_interstate"
					elseif ref:match("^US[ %-]") then
						net = "us_highway"
					elseif ref:match("^[A-Z][A-Z][ %-]%d") then
						local state = ref:sub(1, 2):lower()
						net = "us_" .. state
					elseif ref:match("^E[ %-]?%d") then
						net = "e-road"
					elseif ref:match("^M%d") and highway == "motorway" then
						-- Distinguish Ireland (M50, M7, M8, M18, etc.) vs Great Britain via longitude
						local lon = Centroid()[1]
						if lon < -5.45 then
							net = "ie-motorway"
						else
							net = "gb-motorway"
						end
					elseif ref:match("^A%d") then
						if highway == "trunk" then
							net = "gb-trunk"
						elseif highway == "primary" then
							net = "gb-primary"
						else
							net = "road"
						end
					elseif ref:match("^N%d") then
						net = "ie-national"
					elseif ref:match("^R%d") then
						net = "ie-regional"
					else
						net = "road"
					end
				end

				Attribute("network", net)

				if h ~= highway then
					Attribute("subclass", highway)
				end

				if ref ~= "" then
					local clean_ref = ref
					if net:match("^us_") then
						clean_ref = ref:gsub("^[A-Z]+[ %-]+", "")
					end
					Attribute("ref", clean_ref)
					AttributeNumeric("ref_length", clean_ref:len())
				end
			end
		end
	end

	-- Railways ('transportation' and 'transportation_name', plus 'transportation_name_detail')
	if railway ~= "" then
		Layer("transportation") -- Keep this! Just remove the ", false"
		Attribute("class", railway)
		SetZOrder()
		SetBrunnelAttributes()
		if service ~= "" then
			Attribute("service", service)
			MinZoom(12)
		else
			MinZoom(9)
		end

		Layer("transportation_name") -- Keep this! Just remove the ", false"
		SetNameAttributes()
		SetMultilingualNames()
		MinZoom(14)
		Attribute("class", "rail")
	end

	-- Pier
	if man_made == "pier" then
		Layer("transportation")
		SetZOrder()
		Attribute("class", "pier")
		SetMinZoomByArea()
	end

	-- 'Ferry'
	if route == "ferry" then
		Layer("transportation")
		Attribute("class", "ferry")
		SetZOrder()
		MinZoom(9)
		SetBrunnelAttributes()

		Layer("transportation_name")
		SetNameAttributes()
		SetMultilingualNames()
		MinZoom(12)
		Attribute("class", "ferry")
	end

	-- 'Aeroway'
	if aeroway ~= "" then
		-- Use the correct function based on whether it's a polygon or a line
		if isClosed then
			Layer("aeroway")
		else
			Layer("aeroway")
		end

		Attribute("class", aeroway)
		Attribute("ref", Find("ref"))
		write_name = true
	end

	-- 'aerodrome_label'
	if aeroway == "aerodrome" then
		Layer("aerodrome_label")
		SetNameAttributes()
		Attribute("iata", Find("iata"))
		SetEleAttributes()
		Attribute("icao", Find("icao"))

		local aerodrome = Find(aeroway)
		local class
		if aerodromeValues[aerodrome] then
			class = aerodrome
		else
			class = "other"
		end
		Attribute("class", class)
	end

	-- Set 'waterway' and associated
	if waterwayClasses[waterway] and not isClosed then
		if waterway == "river" and Holds("name") then
			Layer("waterway")
		else
			Layer("waterway_detail")
		end
		-- Simplified boolean to number logic
		AttributeNumeric("intermittent", Find("intermittent") == "yes" and 1 or 0)
		Attribute("class", waterway)
		SetNameAttributes()
		SetMultilingualNames()
		SetBrunnelAttributes()
	elseif waterway == "boatyard" then
		Layer("landuse") -- Removed isClosed
		Attribute("class", "industrial")
		MinZoom(12)
	elseif waterway == "dam" then
		Layer("building") -- Removed isClosed
	elseif waterway == "fuel" then
		Layer("landuse") -- Removed isClosed
		Attribute("class", "industrial")
		MinZoom(14)
	end

	-- Set names on rivers
	if waterwayClasses[waterway] and not isClosed then
		if waterway == "river" and Holds("name") then
			Layer("water_name")
		else
			Layer("water_name_detail")
			MinZoom(14)
		end
		Attribute("class", waterway)
		SetNameAttributes()
		SetMultilingualNames()
	end

	-- Set 'building' and associated
	if building ~= "" then
		Layer("building")
		SetBuildingHeightAttributes()
		SetMinZoomByArea()
	end

	-- Set 'housenumber'
	if housenumber ~= "" then
		Layer("housenumber")
		Attribute("housenumber", housenumber)
	end

	-- Set 'water'
	if
		natural == "water"
		or natural == "bay"
		or leisure == "swimming_pool"
		or landuse == "reservoir"
		or landuse == "basin"
		or waterClasses[waterway]
	then
		if Find("covered") == "yes" or not isClosed then
			return
		end
		local class = "lake"
		if natural == "bay" then
			class = "ocean"
		elseif waterway ~= "" then
			class = "river"
		end
		if class == "lake" and Find("wikidata") == "Q192770" then
			return
		end
		if class == "ocean" and isClosed and (AreaIntersecting("ocean") / Area() > 0.98) then
			return
		end
		Layer("water")
		SetMinZoomByArea()
		Attribute("class", class)

		if Find("intermittent") == "yes" then
			Attribute("intermittent", 1)
		end
		-- we only want to show the names of actual lakes not every man-made basin that probably doesn't even have a name other than "basin"
		-- examples for which we don't want to show a name:
		--  https://www.openstreetmap.org/way/25958687
		--  https://www.openstreetmap.org/way/27201902
		--  https://www.openstreetmap.org/way/25309134
		--  https://www.openstreetmap.org/way/24579306
		if Holds("name") and natural == "water" and water ~= "basin" and water ~= "wastewater" then
			Layer("water_name_detail")
			SetNameAttributes()
			SetMultilingualNames()
			SetMinZoomByArea()
			Attribute("class", class)
		end

		return -- in case we get any landuse processing
	end

	-- Set 'landcover' (from landuse, natural, leisure)
	local l = landuse
	if l == "" then
		l = natural
	end
	if l == "" then
		l = leisure
	end
	if landcoverKeys[l] then
		Layer("landcover")
		SetMinZoomByArea()
		Attribute("class", landcoverKeys[l])
		if l == "wetland" then
			Attribute("subclass", Find("wetland"))
		else
			Attribute("subclass", l)
		end
		write_name = true

	-- Set 'landuse'
	else
		if l == "" then
			l = amenity
		end
		if l == "" then
			l = tourism
		end
		if landuseKeys[l] then
			Layer("landuse")
			Attribute("class", l)

			-- This uses your new logic with the ZRES13 "safety valve"
			SetMinZoomByArea()

			-- Special logic for residential (prevents grey "noise" at low zooms)
			if l == "residential" then
				-- This forces residential to wait until at least zoom 12
				MinZoom(12)
			end
			write_name = true
		end
	end

	-- Parks
	-- **** name?
	if boundary == "national_park" then
		Layer("park")
		Attribute("class", boundary)
		SetNameAttributes()
	elseif leisure == "nature_reserve" then
		Layer("park")
		Attribute("class", leisure)
		SetNameAttributes()
	end

	-- POIs ('poi' and 'poi_detail')
	local rank, class, subclass = GetPOIRank()
	if rank then
		WritePOI(class, subclass, rank)
		return
	end

	-- Catch-all
	if (building ~= "" or write_name) and Holds("name") then
		Layer("poi_detail")
		SetNameAttributes()
		SetMultilingualNames()
		if write_name then
			rank = 6
		else
			rank = 25
		end
		AttributeNumeric("rank", rank)
	end
end

-- Remap coastlines
function attribute_function(attr, layer)
	if attr["featurecla"] == "Glaciated areas" then
		return { subclass = "glacier" }
	elseif attr["featurecla"] == "Antarctic Ice Shelf" then
		return { subclass = "ice_shelf" }
	elseif attr["featurecla"] == "Urban area" then
		return { class = "residential" }
	else
		return { class = "ocean" }
	end
end

-- ==========================================================
-- Common functions

-- Write a way centroid to POI layer
function WritePOI(class, subclass, rank)
	local layer = "poi"
	if rank > 4 then
		layer = "poi_detail"
	end
	Layer(layer)
	SetNameAttributes()
	SetMultilingualNames()
	AttributeNumeric("rank", rank)
	Attribute("class", class)
	Attribute("subclass", subclass)
end

-- Set name attributes on any object
-- The multilingual name injector. A bolt-on, deliberately: SetNameAttributes()
-- keeps writing `name` and `name:latin` for all sixteen of its call sites, and
-- this runs beside it at the eleven that belong to place, water,
-- transportation_name and poi. Ripping the factory function out would mean
-- rebuilding its logic and touching five layers we do not translate.
--
-- Unrolled rather than looped on purpose: `"name:" .. lang` allocates a string
-- on every pass, and this runs per labelled feature.
--
-- A translation equal to the base name is not written -- the style's coalesce
-- falls back to `name` anyway, so it renders identically. On the Natural Earth
-- label tilesets that dropped 61,000 of 447,000 names, 14%.
--
-- Attribute keys use an underscore (name_es) to match those tilesets.
function SetMultilingualNames()
	local base = Find("name")
	local sq = Find("name:sq")
	if sq ~= "" and sq ~= base then Attribute("name_sq", sq) end
	local ar = Find("name:ar")
	if ar ~= "" and ar ~= base then Attribute("name_ar", ar) end
	local en = Find("name:en")
	if en ~= "" and en ~= base then Attribute("name_en", en) end
	local es = Find("name:es")
	if es ~= "" and es ~= base then Attribute("name_es", es) end
	local fr = Find("name:fr")
	if fr ~= "" and fr ~= base then Attribute("name_fr", fr) end
	local it = Find("name:it")
	if it ~= "" and it ~= base then Attribute("name_it", it) end
	local ja = Find("name:ja")
	if ja ~= "" and ja ~= base then Attribute("name_ja", ja) end
	local pt = Find("name:pt")
	if pt ~= "" and pt ~= base then Attribute("name_pt", pt) end
	local ru = Find("name:ru")
	if ru ~= "" and ru ~= base then Attribute("name_ru", ru) end
	local zh = Find("name:zh")
	if zh ~= "" and zh ~= base then Attribute("name_zh", zh) end

	-- Welsh, Irish and Scottish Gaelic. Not in Strings.swift; added because they
	-- are the only DENSE translation tagging in this extract -- 121,133 objects
	-- carry name:ga and 37,899 carry name:cy, against 7,104 for all nine of our
	-- languages combined. Free to carry: Latin script, every face has the glyphs.
	-- They are what makes this build verifiable. Drop them if the map does not
	-- want them.
	local cy = Find("name:cy")
	if cy ~= "" and cy ~= base then Attribute("name_cy", cy) end

	local ga = Find("name:ga")
	if ga ~= "" and ga ~= base then Attribute("name_ga", ga) end

	local gd = Find("name:gd")
	if gd ~= "" and gd ~= base then Attribute("name_gd", gd) end
end

function SetNameAttributes()
	local name = Find("name"), iname
	local main_written = name
	-- if we have a preferred language, then write that (if available), and additionally write the base name tag
	if preferred_language and Holds("name:" .. preferred_language) then
		iname = Find("name:" .. preferred_language)
		Attribute(preferred_language_attribute, iname)
		if iname ~= name and default_language_attribute then
			Attribute(default_language_attribute, name)
		else
			main_written = iname
		end
	else
		Attribute(preferred_language_attribute, name)
	end
	-- then set any additional languages
	for i, lang in ipairs(additional_languages) do
		iname = Find("name:" .. lang)
		if iname == "" then
			iname = name
		end
		if iname ~= main_written then
			Attribute("name:" .. lang, iname)
		end
	end
end

-- Set ele and ele_ft on any object
function SetEleAttributes()
	local ele = Find("ele")
	if ele ~= "" then
		local meter = math.floor(tonumber(ele) or 0)
		local feet = math.floor(meter * 3.2808399)
		AttributeNumeric("ele", meter)
		AttributeNumeric("ele_ft", feet)
	end
end

function SetBrunnelAttributes()
	if Find("bridge") == "yes" then
		Attribute("brunnel", "bridge")
	elseif Find("tunnel") == "yes" then
		Attribute("brunnel", "tunnel")
	elseif Find("ford") == "yes" then
		Attribute("brunnel", "ford")
	end
end

-- Set minimum zoom level by area
function SetMinZoomByArea()
	local area = Area()
	-- SAFETY CHECK: If area is missing, zero, or negative (malformed data),
	-- assign to a high zoom and exit immediately to prevent Status 136.
	if not area or area <= 0 then
		MinZoom(14)
		return
	end
	if area > ZRES5 ^ 2 then
		MinZoom(6)
	elseif area > ZRES6 ^ 2 then
		MinZoom(7)
	elseif area > ZRES7 ^ 2 then
		MinZoom(8)
	elseif area > ZRES8 ^ 2 then
		MinZoom(9)
	elseif area > ZRES9 ^ 2 then
		MinZoom(10)
	elseif area > ZRES10 ^ 2 then
		MinZoom(11)
	elseif area > ZRES11 ^ 2 then
		MinZoom(12)
	elseif area > ZRES12 ^ 2 then
		MinZoom(13)
	elseif area > ZRES13 ^ 2 then -- Added one more threshold
		MinZoom(14)
	else
		MinZoom(15) -- This hides tiny objects from the heavy Z14 tiles
	end
end

-- Calculate POIs (typically rank 1-4 go to 'poi' z12-14, rank 5+ to 'poi_detail' z14)
-- returns rank, class, subclass
function GetPOIRank()
	local k, list, v, class, rank

	-- Can we find the tag?
	for k, list in pairs(poiTags) do
		if list[Find(k)] then
			v = Find(k) -- k/v are the OSM tag pair
			class = poiClasses[v] or k
			rank = poiClassRanks[class] or 25
			return rank, class, v
		end
	end

	-- Catch-all for shops
	local shop = Find("shop")
	if shop ~= "" then
		return poiClassRanks["shop"], "shop", shop
	end

	-- Nothing found
	return nil, nil, nil
end

function SetBuildingHeightAttributes()
	local height = tonumber(Find("height"), 10)
	local minHeight = tonumber(Find("min_height"), 10)
	local levels = tonumber(Find("building:levels"), 10)
	local minLevel = tonumber(Find("building:min_level"), 10)

	local renderHeight = BUILDING_FLOOR_HEIGHT
	if height or levels then
		renderHeight = height or (levels * BUILDING_FLOOR_HEIGHT)
	end
	local renderMinHeight = 0
	if minHeight or minLevel then
		renderMinHeight = minHeight or (minLevel * BUILDING_FLOOR_HEIGHT)
	end

	-- Fix upside-down buildings
	if renderHeight < renderMinHeight then
		renderHeight = renderHeight + renderMinHeight
	end

	AttributeNumeric("render_height", renderHeight)
	AttributeNumeric("render_min_height", renderMinHeight)
end

-- Implement z_order as calculated by Imposm
-- See https://imposm.org/docs/imposm3/latest/mapping.html#wayzorder for details.
function SetZOrder()
	local highway = Find("highway")
	local layer = tonumber(Find("layer"))
	local bridge = Find("bridge")
	local tunnel = Find("tunnel")
	local zOrder = 0
	if bridge ~= "" and bridge ~= "no" then
		zOrder = zOrder + 10
	elseif tunnel ~= "" and tunnel ~= "no" then
		zOrder = zOrder - 10
	end
	if not (layer == nil) then
		if layer > 7 then
			layer = 7
		elseif layer < -7 then
			layer = -7
		end
		zOrder = zOrder + layer * 10
	end
	local hwClass = 0
	-- See https://github.com/omniscale/imposm3/blob/53bb80726ca9456e4a0857b38803f9ccfe8e33fd/mapping/columns.go#L251
	if highway == "motorway" then
		hwClass = 9
	elseif highway == "trunk" then
		hwClass = 8
	elseif highway == "primary" then
		hwClass = 6
	elseif highway == "secondary" then
		hwClass = 5
	elseif highway == "tertiary" then
		hwClass = 4
	else
		hwClass = 3
	end
	zOrder = zOrder + hwClass
	ZOrder(zOrder)
end

-- ==========================================================
-- Lua utility functions

function split(inputstr, sep) -- https://stackoverflow.com/a/7615129/4288232
	if sep == nil then
		sep = "%s"
	end
	local t = {}
	i = 1
	for str in string.gmatch(inputstr, "([^" .. sep .. "]+)") do
		t[i] = str
		i = i + 1
	end
	return t
end

-- vim: tabstop=2 shiftwidth=2 noexpandtab
