// Builds assets/data/food_calories.csv: 100 everyday foods from the
// Indonesian Food Composition Table (TKPI, Kaggle CC0 copy), each traced to
// its TKPI row id, with English and Malay names and matching words.
// Usage: node build_food_csv.js <nutrition.csv> <output.csv>
const fs = require('fs');
const [, , input, output] = process.argv;

// Minimal CSV parser (quoted fields allowed).
function parse(text) {
  const rows = [];
  for (const line of text.split(/\r?\n/)) {
    if (!line.trim()) continue;
    const cells = [];
    let cur = '';
    let q = false;
    for (let i = 0; i < line.length; i++) {
      const c = line[i];
      if (q) {
        if (c === '"' && line[i + 1] === '"') { cur += '"'; i++; }
        else if (c === '"') q = false;
        else cur += c;
      } else if (c === '"') q = true;
      else if (c === ',') { cells.push(cur); cur = ''; }
      else cur += c;
    }
    cells.push(cur);
    rows.push(cells);
  }
  return rows;
}
const rows = parse(fs.readFileSync(input, 'utf8'));
const header = rows.shift();
const col = (n) => header.indexOf(n);
const byId = new Map(rows.map((r) => [Number(r[col('id')]), r]));

// [TKPI id, English, Malay, matching words (;), note]
const foods = [
  // Rice, noodles and porridge
  [921, 'Plain rice', 'Nasi putih', 'rice;white rice;steamed rice;nasi', ''],
  [922, 'Brown rice', 'Nasi beras perang', 'brown rice;nasi beras merah', ''],
  [930, 'Coconut milk rice', 'Nasi lemak (nasi sahaja)', 'nasi lemak;coconut rice;nasi uduk;santan rice', 'Rice only; add sambal, egg and anchovies separately'],
  [924, 'Fried rice', 'Nasi goreng', 'fried rice;nasi goreng;nasi goreng kampung', ''],
  [927, 'Ghee rice', 'Nasi minyak', 'ghee rice;nasi minyak;nasi briyani', ''],
  [928, 'Mixed rice', 'Nasi campur', 'mixed rice;economy rice;nasi campur;nasi rames', 'Rice with side dishes'],
  [175, 'Rice porridge', 'Bubur nasi', 'porridge;congee;bubur;rice porridge', ''],
  [893, 'Chicken noodles', 'Mi ayam', 'chicken noodles;mee ayam;mi ayam', ''],
  [894, 'Meatball noodles', 'Mi bebola daging', 'meatball noodles;mee bakso;mi bakso', ''],
  [900, 'Wonton noodles', 'Mi wantan', 'wonton noodles;wantan mee;mee wantan;mie pangsit', ''],
  [889, 'Yellow noodles (cooked)', 'Mi kuning', 'yellow noodles;mee kuning;noodles', ''],
  [138, 'Fried rice vermicelli', 'Bihun goreng', 'fried vermicelli;bihun goreng;mee hoon goreng;fried bee hoon', ''],
  [822, 'Laksa', 'Laksa', 'laksa;curry laksa;asam laksa', ''],
  [64, 'Meatball soup', 'Sup bebola daging', 'meatball;meatballs;bakso;bebola daging', ''],
  [1141, 'Steamed dumplings', 'Siew mai', 'dumpling;dumplings;siu mai;siew mai;siomay', ''],
  // Bread, eggs and breakfast
  [1051, 'White bread', 'Roti putih', 'bread;white bread;toast;roti bakar;roti putih', ''],
  [1052, 'Wholemeal bread', 'Roti mil penuh', 'wholemeal bread;brown bread;whole wheat bread', ''],
  [877, 'Murtabak', 'Murtabak', 'murtabak;martabak;martabak india', ''],
  [876, 'Sweet pancake', 'Apam balik', 'apam balik;martabak manis;terang bulan;peanut pancake', ''],
  [148, 'Biscuits', 'Biskut', 'biscuit;biscuits;cracker;crackers;biskut;cookies', ''],
  [1215, 'Chicken egg', 'Telur ayam', 'egg;eggs;boiled egg;half boiled egg;telur;telur rebus', ''],
  [1218, 'Fried egg', 'Telur goreng', 'fried egg;sunny side up;telur mata;telur goreng', ''],
  [1219, 'Omelette', 'Telur dadar', 'omelette;omelet;telur dadar', ''],
  [1227, 'Salted duck egg', 'Telur masin', 'salted egg;salted duck egg;telur masin;telur asin', ''],
  [1228, 'Quail eggs', 'Telur puyuh', 'quail egg;quail eggs;telur puyuh', ''],
  // Meat, chicken and curries
  [40, 'Fried chicken', 'Ayam goreng', 'fried chicken;ayam goreng;chicken thigh;chicken drumstick', 'Thigh'],
  [37, 'Fried chicken breast', 'Dada ayam goreng', 'fried chicken breast;chicken breast;dada ayam', ''],
  [1045, 'Beef rendang', 'Rendang daging', 'rendang;beef rendang;rendang daging', ''],
  [397, 'Mutton curry', 'Gulai kambing', 'mutton curry;kari kambing;gulai kambing;lamb curry', ''],
  [395, 'Fish curry', 'Gulai ikan', 'fish curry;kari ikan;gulai ikan;asam pedas', ''],
  [232, 'Beef', 'Daging lembu', 'beef;daging lembu;daging sapi', ''],
  [229, 'Mutton', 'Daging kambing', 'mutton;lamb;goat;daging kambing', ''],
  [1145, 'Beef soup', 'Sup daging', 'beef soup;sup daging;sup tulang', ''],
  [1147, 'Mutton soup', 'Sup kambing', 'mutton soup;sup kambing', ''],
  [1155, 'Soto (meat soup)', 'Soto', 'soto;soto ayam;soto daging', ''],
  // Fish and seafood
  [462, 'Indian mackerel', 'Ikan kembung', 'mackerel;ikan kembung;kembung', ''],
  [503, 'Yellowstripe scad', 'Ikan selar', 'ikan selar;selar;scad', ''],
  [524, 'Tuna (tongkol)', 'Ikan tongkol', 'tuna;ikan tongkol;tongkol', ''],
  [428, 'Pomfret', 'Ikan bawal', 'pomfret;ikan bawal;bawal', ''],
  [456, 'Red snapper', 'Ikan merah', 'red snapper;snapper;ikan merah;ikan kakap', ''],
  [487, 'Patin fish', 'Ikan patin', 'patin;ikan patin;silver catfish', ''],
  [468, 'Fried catfish', 'Ikan keli goreng', 'fried catfish;ikan keli goreng;ikan lele goreng;catfish', ''],
  [411, 'Fried anchovies', 'Ikan bilis goreng', 'anchovies;anchovy;ikan bilis;ikan bilis goreng', ''],
  [222, 'Fried squid', 'Sotong goreng', 'fried squid;calamari;sotong goreng', ''],
  [223, 'Squid', 'Sotong', 'squid;sotong;cumi', ''],
  [1327, 'Prawns', 'Udang', 'prawn;prawns;shrimp;udang', ''],
  [717, 'Crab', 'Ketam', 'crab;ketam;kepiting', ''],
  [718, 'Cockles', 'Kerang', 'cockles;cockle;kerang;clams', ''],
  // Tofu and tempeh
  [1186, 'Tofu', 'Tauhu', 'tofu;tauhu;tahu;bean curd', ''],
  [1187, 'Fried tofu', 'Tauhu goreng', 'fried tofu;tauhu goreng;tahu goreng', ''],
  [1243, 'Tempeh', 'Tempe', 'tempeh;tempe', ''],
  [1244, 'Fried tempeh', 'Tempe goreng', 'fried tempeh;tempe goreng', ''],
  // Vegetables
  [677, 'Stir-fried water spinach', 'Kangkung goreng', 'kangkung;water spinach;kangkung belacan;morning glory', ''],
  [84, 'Spinach', 'Bayam', 'spinach;bayam', ''],
  [640, 'Stir-fried long beans', 'Kacang panjang goreng', 'long beans;kacang panjang', ''],
  [1196, 'Stir-fried bean sprouts', 'Taugeh goreng', 'bean sprouts;taugeh;tauge', ''],
  [1105, 'Mustard greens', 'Sawi', 'sawi;choy sum;mustard greens;green vegetables', ''],
  [1106, 'Chinese cabbage', 'Sawi putih', 'chinese cabbage;sawi putih;napa cabbage;pak choy', ''],
  [1120, 'Vegetable soup', 'Sup sayur', 'vegetable soup;sup sayur', ''],
  [1113, 'Sour vegetable soup', 'Sayur asam', 'sayur asam;sour vegetable soup', ''],
  [356, 'Gado-gado (vegetables with peanut sauce)', 'Pecal', 'gado gado;pecal;pecel;vegetables peanut sauce', ''],
  [1344, 'Carrot (boiled)', 'Lobak merah', 'carrot;carrots;lobak merah', ''],
  [1305, 'Tomato', 'Tomato', 'tomato;tomatoes', ''],
  [1285, 'Eggplant', 'Terung', 'eggplant;brinjal;aubergine;terung', ''],
  [713, 'Potato', 'Kentang', 'potato;potatoes;kentang', ''],
  [1317, 'Sweet potato (boiled)', 'Keledek rebus', 'sweet potato;keledek;ubi keledek', ''],
  [1139, 'Cassava (steamed)', 'Ubi kayu kukus', 'cassava;tapioca;ubi kayu', ''],
  [534, 'Corn (boiled)', 'Jagung rebus', 'corn;sweet corn;jagung', ''],
  // Fruit
  [998, 'Banana', 'Pisang', 'banana;bananas;pisang;pisang berangan', ''],
  [19, 'Apple', 'Epal', 'apple;apples;epal', ''],
  [579, 'Orange', 'Oren', 'orange;oranges;oren;limau manis', ''],
  [870, 'Mango', 'Mangga', 'mango;mangoes;mangga', ''],
  [982, 'Papaya', 'Betik', 'papaya;betik', ''],
  [1127, 'Watermelon', 'Tembikai', 'watermelon;tembikai', ''],
  [916, 'Pineapple', 'Nanas', 'pineapple;nanas', ''],
  [336, 'Durian', 'Durian', 'durian', ''],
  [1030, 'Rambutan', 'Rambutan', 'rambutan', ''],
  [871, 'Mangosteen', 'Manggis', 'mangosteen;manggis', ''],
  [828, 'Langsat', 'Langsat', 'langsat;duku', ''],
  [555, 'Guava', 'Jambu batu', 'guava;jambu batu;jambu biji', ''],
  [554, 'Rose apple', 'Jambu air', 'rose apple;water apple;jambu air', ''],
  [1071, 'Snake fruit', 'Salak', 'snake fruit;salak', ''],
  [884, 'Honeydew melon', 'Tembikai susu', 'honeydew;melon;tembikai susu', ''],
  [6, 'Avocado', 'Avokado', 'avocado;avokado', ''],
  // Kuih, snacks and sweets
  [1002, 'Banana fritters', 'Pisang goreng', 'banana fritter;banana fritters;pisang goreng;goreng pisang', ''],
  [66, 'Vegetable fritters', 'Cucur sayur', 'cucur;vegetable fritter;fritters;bakwan', ''],
  [947, 'Onde-onde', 'Kuih buah melaka', 'onde onde;buah melaka;kuih buah melaka', ''],
  [845, 'Glutinous rice roll with chicken', 'Pulut panggang', 'lemper;pulut panggang;pulut inti;glutinous rice', ''],
  [794, 'Apam', 'Kuih apam', 'apam;kuih apam;steamed rice cake', ''],
  [809, 'Kuih talam', 'Kuih talam', 'kuih talam;talam', ''],
  [752, 'Prawn crackers', 'Keropok udang', 'prawn crackers;keropok udang;crackers;keropok', ''],
  [726, 'Potato chips', 'Kerepek kentang', 'potato chips;crisps;kerepek kentang', ''],
  [729, 'Cassava chips', 'Kerepek ubi', 'cassava chips;tapioca chips;kerepek ubi', ''],
  [645, 'Fried peanuts', 'Kacang goreng', 'peanuts;fried peanuts;kacang goreng;kacang tanah', ''],
  [350, 'Ice cream', 'Aiskrim', 'ice cream;aiskrim', ''],
  // Drinks and dairy
  [1177, 'Fresh milk', 'Susu segar', 'milk;fresh milk;susu;susu segar', ''],
  [1173, 'Soy milk', 'Susu soya', 'soy milk;soya milk;susu soya', ''],
  [1174, 'Sweetened condensed milk', 'Susu pekat manis', 'condensed milk;susu pekat;susu pekat manis', ''],
  [353, 'Rose syrup drink', 'Air sirap', 'sirap;air sirap;syrup drink;rose syrup', ''],
  [700, 'Coconut water', 'Air kelapa muda', 'coconut water;air kelapa;air kelapa muda', ''],
];

const out = [
  'id,tkpi_id,name_en,name_ms,aliases,kcal_per_100g,protein_g,fat_g,carbs_g,tkpi_name,note',
];
const q = (s) => (/[",]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s);
const seen = new Set();
foods.forEach(([tkpi, en, ms, aliases, note], i) => {
  const r = byId.get(tkpi);
  if (!r) throw new Error('No TKPI row ' + tkpi);
  if (seen.has(tkpi)) throw new Error('Duplicate TKPI row ' + tkpi);
  seen.add(tkpi);
  const kcal = Number(r[col('calories')]);
  if (!(kcal >= 0)) throw new Error('Bad kcal ' + tkpi);
  out.push(
    [
      i + 1,
      tkpi,
      q(en),
      q(ms),
      q(aliases),
      kcal,
      Number(r[col('proteins')]),
      Number(r[col('fat')]),
      Number(r[col('carbohydrate')]),
      q(r[col('name')].trim()),
      q(note),
    ].join(','),
  );
});
fs.mkdirSync(require('path').dirname(output), { recursive: true });
fs.writeFileSync(output, out.join('\n') + '\n');
console.log(`${foods.length} foods written to ${output}`);
