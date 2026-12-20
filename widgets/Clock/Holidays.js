// WeatherForecast keeps localized names, not Open-Meteo's country_code.
function normalize(value) {
    return String(value || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").trim().toLowerCase()
}

const countries = {
    AD:"Andorra", AG:"Antigua and Barbuda|Antígua e Barbuda", AI:"Anguilla", AL:"Albania", AM:"Armenia",
    AO:"Angola", AR:"Argentina", AT:"Austria|Österreich", AU:"Australia", AW:"Aruba", AX:"Åland Islands|Ilhas Åland",
    BA:"Bosnia and Herzegovina|Bósnia e Herzegovina", BB:"Barbados", BD:"Bangladesh", BE:"Belgium|Bélgica|Belgique|België",
    BF:"Burkina Faso", BG:"Bulgaria", BH:"Bahrain|Bahrein", BI:"Burundi", BJ:"Benin|Benim", BL:"Saint Barthélemy|São Bartolomeu",
    BM:"Bermuda|Bermudas", BO:"Bolivia", BQ:"Caribbean Netherlands|Países Baixos Caribenhos", BR:"Brazil|Brasil",
    BS:"Bahamas", BW:"Botswana|Botsuana", BY:"Belarus|Bielorrússia", BZ:"Belize", CA:"Canada", CC:"Cocos (Keeling) Islands|Ilhas Cocos",
    CD:"DR Congo|Democratic Republic of the Congo|República Democrática do Congo", CF:"Central African Republic|República Centro-Africana",
    CG:"Congo|Republic of the Congo|República do Congo", CH:"Switzerland|Suíça|Suisse|Schweiz|Svizzera",
    CI:"Ivory Coast|Costa do Marfim|Côte d’Ivoire|Côte d'Ivoire", CK:"Cook Islands|Ilhas Cook", CL:"Chile", CM:"Cameroon|Camarões",
    CN:"China|中国", CO:"Colombia", CR:"Costa Rica", CU:"Cuba", CV:"Cape Verde|Cabo Verde", CW:"Curaçao", CX:"Christmas Island|Ilha Christmas",
    CY:"Cyprus|Chipre", CZ:"Czechia|Czech Republic|República Tcheca|Tchéquia|Česko", DE:"Germany|Deutschland|Alemanha|Alemania|Allemagne",
    DJ:"Djibouti|Djibuti", DK:"Denmark|Dinamarca|Danmark", DM:"Dominica", DO:"Dominican Republic|República Dominicana",
    DZ:"Algeria|Argélia", EC:"Ecuador|Equador", EE:"Estonia|Eesti", EG:"Egypt|Egito", ER:"Eritrea", ES:"Spain|Espanha|España",
    ET:"Ethiopia|Etiópia", FI:"Finland|Finlândia|Suomi", FK:"Falkland Islands|Ilhas Malvinas", FM:"Micronesia",
    FO:"Faroe Islands|Ilhas Faroé", FR:"France|França|Francia", GA:"Gabon|Gabão",
    GB:"United Kingdom|Reino Unido|Great Britain|UK|Royaume-Uni", GD:"Grenada|Granada", GE:"Georgia",
    GF:"French Guiana|Guiana Francesa", GG:"Guernsey", GH:"Ghana|Gana", GI:"Gibraltar", GL:"Greenland|Groenlândia",
    GM:"Gambia", GN:"Guinea|Guiné", GP:"Guadeloupe|Guadalupe", GQ:"Equatorial Guinea|Guiné Equatorial",
    GR:"Greece|Grécia|Ελλάδα", GT:"Guatemala", GW:"Guinea-Bissau|Guiné-Bissau", GY:"Guyana|Guiana", HK:"Hong Kong",
    HN:"Honduras", HR:"Croatia|Croácia|Hrvatska", HT:"Haiti", HU:"Hungary|Hungria|Magyarország", ID:"Indonesia",
    IE:"Ireland|Irlanda", IM:"Isle of Man|Ilha de Man", IQ:"Iraq|Iraque", IS:"Iceland|Islândia|Ísland", IT:"Italy|Itália",
    JE:"Jersey", JM:"Jamaica", JP:"Japan|Japão|日本", KE:"Kenya|Quênia", KH:"Cambodia|Camboja", KI:"Kiribati",
    KM:"Comoros|Comores", KN:"Saint Kitts and Nevis|São Cristóvão e Névis", KR:"South Korea|Coreia do Sul|대한민국",
    KY:"Cayman Islands|Ilhas Cayman", KZ:"Kazakhstan|Cazaquistão", LC:"Saint Lucia|Santa Lúcia", LI:"Liechtenstein",
    LR:"Liberia", LS:"Lesotho|Lesoto", LT:"Lithuania|Lituânia|Lietuva", LU:"Luxembourg|Luxemburgo", LV:"Latvia|Letônia|Latvija",
    LY:"Libya|Líbia", MA:"Morocco|Marrocos", MC:"Monaco", MD:"Moldova|Moldávia", ME:"Montenegro", MF:"Saint Martin|São Martinho",
    MG:"Madagascar", MH:"Marshall Islands|Ilhas Marshall", MK:"North Macedonia|Macedônia do Norte", ML:"Mali",
    MN:"Mongolia", MP:"Northern Mariana Islands|Ilhas Marianas do Norte", MQ:"Martinique|Martinica", MR:"Mauritania",
    MS:"Montserrat", MT:"Malta", MW:"Malawi|Maláui", MX:"Mexico", MZ:"Mozambique|Moçambique", NA:"Namibia",
    NC:"New Caledonia|Nova Caledônia", NE:"Niger", NF:"Norfolk Island|Ilha Norfolk", NG:"Nigeria", NI:"Nicaragua",
    NL:"Netherlands|Países Baixos|Holanda|Nederland", NO:"Norway|Noruega|Norge", NR:"Nauru", NU:"Niue",
    NZ:"New Zealand|Nova Zelândia", PA:"Panama", PE:"Peru", PF:"French Polynesia|Polinésia Francesa",
    PG:"Papua New Guinea|Papua-Nova Guiné", PH:"Philippines|Filipinas", PL:"Poland|Polônia|Polska",
    PM:"Saint Pierre and Miquelon|São Pedro e Miquelão", PN:"Pitcairn Islands|Ilhas Pitcairn", PR:"Puerto Rico|Porto Rico",
    PT:"Portugal", PW:"Palau", PY:"Paraguay|Paraguai", RO:"Romania", RS:"Serbia|Sérvia", RU:"Russia|Rússia|Россия",
    RW:"Rwanda|Ruanda", SB:"Solomon Islands|Ilhas Salomão", SC:"Seychelles|Seicheles", SD:"Sudan|Sudão",
    SE:"Sweden|Suécia|Sverige", SG:"Singapore|Singapura|Cingapura", SH:"Saint Helena, Ascension and Tristan da Cunha|Santa Helena",
    SI:"Slovenia|Eslovênia|Slovenija", SJ:"Svalbard and Jan Mayen|Svalbard e Jan Mayen", SK:"Slovakia|Eslováquia|Slovensko",
    SL:"Sierra Leone|Serra Leoa", SM:"San Marino", SN:"Senegal", SO:"Somalia", SR:"Suriname", SS:"South Sudan|Sudão do Sul",
    ST:"São Tomé and Príncipe|São Tomé e Príncipe", SV:"El Salvador", SX:"Sint Maarten", SY:"Syria|Síria",
    SZ:"Eswatini|Essuatíni", TC:"Turks and Caicos Islands|Ilhas Turcas e Caicos", TD:"Chad|Chade", TG:"Togo", TK:"Tokelau",
    TN:"Tunisia", TO:"Tonga", TR:"Türkiye|Turkey|Turquia", TT:"Trinidad and Tobago|Trinidad e Tobago",
    TV:"Tuvalu", TZ:"Tanzania", UA:"Ukraine|Ucrânia|Україна", UG:"Uganda", US:"United States|United States of America|Estados Unidos|Estados Unidos da América|USA|EUA|États-Unis|Vereinigte Staaten",
    UY:"Uruguay|Uruguai", VA:"Vatican City|Vaticano", VC:"Saint Vincent and the Grenadines|São Vicente e Granadinas",
    VE:"Venezuela", VG:"British Virgin Islands|Ilhas Virgens Britânicas", VI:"United States Virgin Islands|Ilhas Virgens Americanas",
    VN:"Vietnam|Vietnã|Việt Nam", VU:"Vanuatu", WF:"Wallis and Futuna|Wallis e Futuna", WS:"Samoa", YE:"Yemen|Iêmen",
    ZA:"South Africa|África do Sul", ZM:"Zambia", ZW:"Zimbabwe|Zimbábue"
}

function region(place, systemLocale) {
    const system = systemLocale.name.split("_").pop()
    const name = normalize(place?.country)
    const code = !place ? system : Object.keys(countries).find(key =>
        key.toLowerCase() === name || normalize(countries[key]).split("|").includes(name))
        || (name && name === normalize(systemLocale.nativeTerritoryName) ? system : "")
    const state = normalize(place?.admin1).replace(/^state of /, "")
    const sp = code === "BR" && (state === "sao paulo" || state === "sp")
    const ba = code === "BR" && (state === "bahia" || state === "ba")
    const local = sp ? "SP" : ba ? "BA" : code
    return { code: countries[code] ? code : "", local, label: sp || ba ? local + " · BR" : place?.country || systemLocale.nativeTerritoryName || system }
}

function easter(year) {
    const a = year % 19
    const b = Math.floor(year / 100)
    const c = year % 100
    const d = Math.floor(b / 4)
    const e = b % 4
    const f = Math.floor((b + 8) / 25)
    const g = Math.floor((b - f + 1) / 3)
    const h = (19 * a + b - d - g + 15) % 30
    const i = Math.floor(c / 4)
    const k = c % 4
    const l = (32 + 2 * e + 2 * i - h - k + 7 * 100) % 7
    const m = Math.floor((a + 11 * h + 22 * l) / 451)
    const month = Math.floor((h + l - 7 * m + 114) / 31)
    const day = (h + l - 7 * m + 114) % 31 + 1
    return new Date(year, month - 1, day, 12)
}

function forYear(year, region) {
    if (!region)
        return []
    const entries = []
    function add(month, day, nameKey, scopeKey) {
        if (scopeKey === "holiday.scopeSaoPaulo" && region !== "SP")
            return
        entries.push({ month: month, day: day, nameKey: nameKey, scopeKey: scopeKey })
    }

    add(0, 1, "holiday.newYearsDay", "holiday.scopeNational")
    add(3, 21, "holiday.tiradentes", "holiday.scopeNational")
    add(4, 1, "holiday.laborDay", "holiday.scopeNational")
    if (region === "BA")
        add(6, 2, "holiday.bahiaIndependence", "holiday.scopeBahia")
    add(6, 9, "holiday.constitutionalistRevolution", "holiday.scopeSaoPaulo")
    add(8, 7, "holiday.brazilianIndependenceDay", "holiday.scopeNational")
    add(9, 12, "holiday.ourLadyOfAparecida", "holiday.scopeNational")
    add(10, 2, "holiday.allSoulsDay", "holiday.scopeNational")
    add(10, 15, "holiday.proclamationOfTheRepublic", "holiday.scopeNational")
    add(10, 20, "holiday.blackAwarenessDay", "holiday.scopeNational")
    add(11, 25, "holiday.christmasDay", "holiday.scopeNational")

    const sunday = easter(year)
    const friday = new Date(year, sunday.getMonth(), sunday.getDate() - 2, 12)
    add(friday.getMonth(), friday.getDate(), "holiday.goodFriday", "holiday.scopeNational")

    return entries.sort((left, right) => left.month - right.month || left.day - right.day)
}

function parse(data, code, year) {
    if (!Array.isArray(data) || !data.length || data.length > 1000)
        return null
    const result = []
    for (const item of data) {
        if (item?.countryCode !== code || !/^\d{4}-\d\d-\d\d$/.test(item.date)
            || !Array.isArray(item.types) || typeof item.name !== "string" || typeof item.localName !== "string")
            return null
        const [y, m, day] = item.date.split("-").map(Number)
        if (y !== year || m < 1 || m > 12 || day < 1 || day > new Date(y, m, 0).getDate())
            return null
        if (item.global === true && item.types.includes("Public"))
            result.push({ month: m - 1, day, name: item.name, localName: item.localName, scopeKey: "holiday.scopeNational" })
    }
    return result
}
