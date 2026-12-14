/// Label chip kategori skin. Sama seperti `SkinDef.name`, ini **data** dan
/// tidak diterjemahkan; id yang butuh ejaan khusus didaftarkan di sini.
const skinThemeNames = {
  'newyear': 'New Year',
  'photobox': 'Photobox',
  'kpop': 'K-Pop',
};

String skinThemeLabel(String id) => skinThemeNames[id] ??
    (id.isEmpty ? id : id[0].toUpperCase() + id.substring(1));
