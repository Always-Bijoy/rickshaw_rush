import 'store.dart';

/// All text in the game, English first and Bangla second.
String _t(String en, String bn) => Store.it.bangla ? bn : en;

/// A number in the digits of the current language.
String num_(int n) => Store.it.bangla
    ? '$n'.split('').map((c) => c == '-' ? c : '০১২৩৪৫৬৭৮৯'[int.parse(c)]).join()
    : '$n';

abstract final class Words {
  static String get tagline => _t('Clear the jam. Fill every seat.', 'জ্যাম ছাড়ান, সিট ভরুন।');
  static String level(int n) => _t('Level ${num_(n)}', 'লেভেল ${num_(n)}');
  static String get play => _t('Play', 'খেলুন');
  static String get daily => _t('Daily jam', 'আজকের জ্যাম');
  static String get dailyNew =>
      _t('Win ${num_(dailyPrize)} coins', 'জিতুন ${num_(dailyPrize)} কয়েন');
  static String dailyDone(int days) => days > 1
      ? _t('Done, ${num_(days)} days in a row', 'শেষ, টানা ${num_(days)} দিন')
      : _t('Done for today', 'আজ শেষ');
  static String get garage => _t('My rickshaw', 'আমার রিকশা');
  static String get garageHow => _t('Paint and decorate', 'আঁকুন, সাজান');
  static String get city => _t('City map', 'শহরের ম্যাপ');
  static String areaLocked(int level) =>
      _t('Opens after level ${num_(level)}', 'লেভেল ${num_(level)} শেষে খুলবে');

  static String get back => _t('Back', 'ফিরুন');
  static String get settings => _t('Settings', 'সেটিংস');
  static String get sound => _t('Sound', 'শব্দ');
  static String get buzz => _t('Vibration', 'কম্পন');
  static String get symbols => _t('Show a shape for each colour', 'প্রতিটি রঙের সাথে চিহ্ন দেখান');
  static String get language => _t('Language', 'ভাষা');
  static String get close => _t('Close', 'বন্ধ করুন');
  static String get done => _t('Done', 'ঠিক আছে');

  static String waiting(int n) =>
      _t(n == 1 ? '1 waiting' : '${num_(n)} waiting', '${num_(n)} জন অপেক্ষায়');
  static String get undo => _t('Undo', 'ফেরত');
  static String get hint => _t('Hint', 'ইশারা');
  static String get spot => _t('Extra spot', 'বাড়তি জায়গা');
  static String get restart => _t('Restart', 'আবার শুরু');
  static String get noCoins => _t('Not enough coins yet.', 'এখনও যথেষ্ট কয়েন নেই।');
  static String get noWay => _t(
    'I see no way through from here. Undo a move first.',
    'এখান থেকে পথ দেখছি না। আগে একটি চাল ফেরত নিন।',
  );
  static String get noRoom =>
      _t('The stand is full. Fill a rickshaw first.', 'স্ট্যান্ড ভর্তি। আগে একটি রিকশা ভরুন।');

  static String get tip1 =>
      _t('Tap a rickshaw to drive it to the stand.', 'রিকশায় ট্যাপ করুন, সেটি স্ট্যান্ডে যাবে।');
  static String get tip2 => _t(
    'Passengers board in order, and only their own colour.',
    'যাত্রীরা লাইন ধরে ওঠে, শুধু নিজের রঙের রিকশায়।',
  );
  static String get tipBlocked =>
      _t('It can only leave if the road ahead is clear.', 'সামনের রাস্তা খালি থাকলে তবেই বের হবে।');
  static String get tipVan => _t('Long vans carry 4 passengers.', 'লম্বা ভ্যানে ৪ জন যাত্রী বসে।');
  static String get tipRush => _t(
    'Rush hour! Get the bus out of the way and beat the clock.',
    'রাশ আওয়ার! বাস সরান, সময়ের আগে শেষ করুন।',
  );
  static String get tipVip => _t(
    'VIPs pay extra if you pick them up before their umbrella hits 0. Each tap counts it down.',
    'ছাতার সংখ্যা ০ হওয়ার আগে তুললে ভিআইপি বেশি দেন। প্রতি ট্যাপে ১ কমে।',
  );
  static String get tipRain => _t(
    'Rain! Covered rickshaws show their colour once their road is clear.',
    'বৃষ্টি! পথ খালি হলে ঢাকা রিকশার রং দেখা যাবে।',
  );

  static String cheer(int combo) => switch (combo) {
    2 => _t('Nice!', 'বেশ!'),
    3 => _t('Darun!', 'দারুণ!'),
    4 => _t('Joss!', 'জোস!'),
    _ => _t('Fatafati!', 'ফাটাফাটি!'),
  };

  static String get won => _t('Jam cleared!', 'জ্যাম শেষ!');
  static String wonHow(int combo) => combo > 1
      ? _t('Best combo: ${num_(combo)} in a row', 'সেরা কম্বো: টানা ${num_(combo)}')
      : _t('Fill rickshaws quickly to build a combo.', 'দ্রুত রিকশা ভরে কম্বো বানান।');
  static String get starDone => _t('Clear the jam', 'জ্যাম ছাড়ান');
  static String get starAlone => _t('No help used', 'সাহায্য ছাড়া');
  static String starCombo(int n) => _t('Combo of ${num_(n)}', '${num_(n)}-এর কম্বো');
  static String get wonAll =>
      _t('That was the last level. All of Dhaka is moving!', 'এটাই শেষ লেভেল। পুরো ঢাকা এখন সচল!');
  static String opened(String area) => _t('$area is open', '$area খুলেছে');
  static String get next => _t('Next level', 'পরের লেভেল');
  static String get lost => _t('Stuck in traffic', 'জ্যামে আটকে গেছেন');
  static String get lostHow => _t(
    'Every spot is taken and nobody there wants the next passenger.',
    'সব জায়গা ভর্তি, কিন্তু সামনের যাত্রীর রঙের রিকশা নেই।',
  );
  static String get late => _t('Time is up', 'সময় শেষ');
  static String get lateHow => _t('The rush hour beat you this time.', 'এবার রাশ আওয়ার জিতে গেল।');
  static String get again => _t('Try again', 'আবার চেষ্টা');
  static String get openSpot => _t('Open an extra spot', 'বাড়তি জায়গা খুলুন');
  static String get undoMove => _t('Undo the last move', 'শেষ চাল ফেরত নিন');
  static String get moreTime => _t('30 more seconds', 'আরও ৩০ সেকেন্ড');

  static String part(Part p) => switch (p) {
    Part.hood => _t('Hood', 'হুড'),
    Part.panel => _t('Back plate', 'পেছনের পাত'),
    Part.trim => _t('Trim', 'সাজ'),
  };
  static String design(Part p, int i) => switch (p) {
    Part.hood => [
      _t('Plain', 'সাদামাটা'),
      _t('Dots', 'ফোঁটা'),
      _t('Flowers', 'ফুল'),
      _t('Zigzag', 'আঁকাবাঁকা'),
      _t('Peacock feather', 'ময়ূরপালক'),
      _t('Moon and stars', 'চাঁদ তারা'),
    ][i],
    Part.panel => [
      _t('Bare tin', 'খালি টিন'),
      _t('Water lily', 'শাপলা'),
      _t('Sunset boat', 'সন্ধ্যার নৌকা'),
      _t('Peacock', 'ময়ূর'),
      _t('Tiger', 'বাঘ'),
      _t('Village', 'গ্রাম'),
    ][i],
    Part.trim => [
      _t('None', 'কিছু না'),
      _t('Tassels', 'ঝালর'),
      _t('Marigolds', 'গাঁদা ফুল'),
      _t('Flags', 'পতাকা'),
      _t('Lights', 'বাতি'),
    ][i],
  };
  static String get wearing => _t('On', 'লাগানো');
  static String get use => _t('Use', 'লাগান');
}
