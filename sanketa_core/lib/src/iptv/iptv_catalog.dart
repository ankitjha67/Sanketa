/// Predefined IPTV playlist catalog from multiple community sources.
///
/// Primary: iptv-org/iptv GitHub Pages CDN — the largest community-maintained
/// dataset of free-to-air and legal streams (136k+ channels).
/// Secondary: Free-TV/IPTV — a curated HD-first subset.
///
/// No pirated, paywalled, or DRM-circumventing content is included.
library;

import 'iptv_models.dart';

class IptvCatalog {
  const IptvCatalog._();

  static const _base = 'https://iptv-org.github.io/iptv';
  static const _freeTv = 'https://raw.githubusercontent.com/Free-TV/IPTV/master';
  static const _joevess = 'https://raw.githubusercontent.com/joevess/IPTV/main';
  static const _imDazui = 'https://raw.githubusercontent.com/imDazui/Tvlist-awesome-m3u-m3u8/master/m3u';
  static const _akiralereal = 'https://raw.githubusercontent.com/akiralereal/iptv/main';
  static const _collectIptv = 'https://raw.githubusercontent.com/zilong7728/Collect-IPTV/main';
  static const _vbskycn = 'https://live.zbds.top/tv';
  static const _fanmingming = 'https://live.fanmingming.cn/tv/m3u';
  static const _suxuang = 'https://raw.githubusercontent.com/suxuang/myIPTV/master';
  static const _meroser = 'https://raw.githubusercontent.com/Meroser/IPTV/main';
  static const _herbertHe = 'https://herberthe.github.io/iptv-sources';
  static const _guovin = 'https://guovin.github.io/iptv-api';
  static const _ngo5 = 'https://raw.githubusercontent.com/ngo5/IPTV/main';
  static const _dongyubin = 'https://raw.githubusercontent.com/dongyubin/IPTV/main';
  static const _indianGist = 'https://gist.githubusercontent.com/rajmalviyan/f6c2f9ceacf61a55042496db4bdc9b3d/raw';

  // ── Grouped indexes (iptv-org) ──

  static const allChannels = IptvSource(
    id: 'all',
    name: 'All Channels',
    url: '$_base/index.m3u',
    description: 'Every channel (~136k) — large download',
  );

  static const indexByCountry = IptvSource(
    id: 'idx_country',
    name: 'All (by Country)',
    url: '$_base/index.country.m3u',
    description: 'All channels grouped by country',
  );

  static const indexByCategory = IptvSource(
    id: 'idx_category',
    name: 'All (by Category)',
    url: '$_base/index.category.m3u',
    description: 'All channels grouped by category',
  );

  static const indexByLanguage = IptvSource(
    id: 'idx_language',
    name: 'All (by Language)',
    url: '$_base/index.language.m3u',
    description: 'All channels grouped by language',
  );

  // ── Community / external sources ──

  static const community = [
    // ── Curated mega-lists ──
    IptvSource(id: 'ext_freetv', name: 'Free-TV Curated HD', url: '$_freeTv/playlist.m3u8', description: '22k★ Curated HD-first (GitHub)'),
    IptvSource(id: 'ext_iptv_all', name: 'iptv-org Full Index', url: '$_base/index.m3u', description: '145k★ All 136k+ channels'),
    IptvSource(id: 'ext_iptv_country', name: 'iptv-org by Country', url: '$_base/index.country.m3u', description: 'All channels grouped by country'),
    IptvSource(id: 'ext_iptv_category', name: 'iptv-org by Category', url: '$_base/index.category.m3u', description: 'All channels grouped by category'),
    IptvSource(id: 'ext_iptv_language', name: 'iptv-org by Language', url: '$_base/index.language.m3u', description: 'All channels grouped by language'),
    // ── Auto-updated collections ──
    IptvSource(id: 'ext_collect_best', name: 'Collect-IPTV Best', url: '$_collectIptv/best_sorted.m3u', description: '2.8k★ Auto-sorted every 4h'),
    IptvSource(id: 'ext_herbertHe', name: 'iptv-sources Auto', url: '$_herbertHe/iptv_sources.m3u', description: '9.1k★ Auto-updating sources'),
    IptvSource(id: 'ext_guovin', name: 'Guovin IPTV API', url: '$_guovin/result.m3u', description: '26k★ Auto-tested streams'),
    // ── joevess/IPTV (10k★) ──
    IptvSource(id: 'ext_joevess', name: 'joevess IPTV', url: '$_joevess/iptv.m3u8', description: '10k★ Chinese + international'),
    IptvSource(id: 'ext_joevess_home', name: 'joevess Home', url: '$_joevess/home.m3u8', description: 'Compact home playlist'),
    // ── vbskycn/iptv (11k★) ──
    IptvSource(id: 'ext_vbskycn4', name: 'vbskycn IPv4', url: '$_vbskycn/iptv4.m3u', description: '11k★ Chinese TV (IPv4)'),
    IptvSource(id: 'ext_vbskycn6', name: 'vbskycn IPv6', url: '$_vbskycn/iptv6.m3u', description: '11k★ Chinese TV (IPv6)'),
    // ── fanmingming/live (29k★) ──
    IptvSource(id: 'ext_fanmingming', name: 'fanmingming Live', url: '$_fanmingming/demo.m3u', description: '29k★ Chinese TV + logos'),
    IptvSource(id: 'ext_fanmingming6', name: 'fanmingming IPv6', url: '$_fanmingming/ipv6.m3u', description: 'IPv6 version'),
    // ── imDazui/Tvlist (30k★) ──
    IptvSource(id: 'ext_imdazui_cn', name: 'imDazui China', url: '$_imDazui/%E5%9B%BD%E5%86%85%E7%94%B5%E8%A7%86%E5%8F%B0202509.m3u', description: '30k★ Chinese domestic TV'),
    IptvSource(id: 'ext_imdazui_int', name: 'imDazui International', url: '$_imDazui/%E5%9B%BD%E5%A4%96%E7%94%B5%E8%A7%86%E5%8F%B0202409.m3u', description: 'International channels'),
    IptvSource(id: 'ext_imdazui_hktw', name: 'imDazui HK/TW/Macau', url: '$_imDazui/%E5%8F%B0%E6%B9%BE%E9%A6%99%E6%B8%AF%E6%BE%B3%E9%97%A8202506.m3u', description: 'Hong Kong, Taiwan, Macau'),
    IptvSource(id: 'ext_imdazui_ipv6', name: 'imDazui IPv6', url: '$_imDazui/%E7%A7%BB%E5%8A%A8IPV6IPTV%E7%9B%B4%E6%92%AD%E6%BA%90.m3u', description: 'Chinese IPv6 live sources'),
    IptvSource(id: 'ext_imdazui_radio', name: 'imDazui Radio', url: '$_imDazui/%E5%B9%BF%E6%92%AD%E7%94%B5%E5%8F%B0202506.m3u', description: 'Radio stations'),
    // ── akiralereal/iptv (3k★) ──
    IptvSource(id: 'ext_akira', name: 'akiralereal IPTV', url: '$_akiralereal/IPTV.m3u', description: '3k★ 800+ channels with EPG'),
    IptvSource(id: 'ext_akira_overseas', name: 'akiralereal Overseas', url: '$_akiralereal/IPTV-overseas.m3u', description: 'Overseas channels'),
    // ── suxuang/myIPTV (5k★) ──
    IptvSource(id: 'ext_suxuang', name: 'myIPTV HD China', url: '$_suxuang/ipv4.m3u', description: '5k★ HD Chinese satellite TV'),
    // ── Meroser/IPTV (4k★) ──
    IptvSource(id: 'ext_meroser', name: 'Meroser IPTV', url: '$_meroser/IPTV.m3u', description: '4k★ Curated with EPG + logos'),
    // ── dongyubin/IPTV (5k★) ──
    IptvSource(id: 'ext_dongyubin', name: 'dongyubin IPTV', url: '$_dongyubin/m3u/iptv.m3u', description: '5k★ Monthly-updated Chinese'),
    // ── ngo5/IPTV (6k★) ──
    IptvSource(id: 'ext_ngo5', name: 'ngo5 IPTV', url: '$_ngo5/iptv.m3u', description: '6k★ IPv4/IPv6 live sources'),
    // ── India-specific ──
    IptvSource(id: 'ext_indian_gist', name: 'Indian IPTV (Gist)', url: '$_indianGist/indian-iptv.m3u', description: 'Indian channels collection'),
  ];

  // ── Categories (29) ──

  static const byCategory = [
    IptvSource(id: 'cat_animation', name: 'Animation', url: '$_base/categories/animation.m3u', description: 'Animated content', type: IptvSourceType.category),
    IptvSource(id: 'cat_auto', name: 'Auto', url: '$_base/categories/auto.m3u', description: 'Automotive channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_business', name: 'Business', url: '$_base/categories/business.m3u', description: 'Business & finance', type: IptvSourceType.category),
    IptvSource(id: 'cat_classic', name: 'Classic', url: '$_base/categories/classic.m3u', description: 'Classic TV & movies', type: IptvSourceType.category),
    IptvSource(id: 'cat_comedy', name: 'Comedy', url: '$_base/categories/comedy.m3u', description: 'Comedy channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_cooking', name: 'Cooking', url: '$_base/categories/cooking.m3u', description: 'Cooking & food', type: IptvSourceType.category),
    IptvSource(id: 'cat_culture', name: 'Culture', url: '$_base/categories/culture.m3u', description: 'Culture & arts', type: IptvSourceType.category),
    IptvSource(id: 'cat_documentary', name: 'Documentary', url: '$_base/categories/documentary.m3u', description: 'Documentaries', type: IptvSourceType.category),
    IptvSource(id: 'cat_education', name: 'Education', url: '$_base/categories/education.m3u', description: 'Educational content', type: IptvSourceType.category),
    IptvSource(id: 'cat_entertainment', name: 'Entertainment', url: '$_base/categories/entertainment.m3u', description: 'General entertainment', type: IptvSourceType.category),
    IptvSource(id: 'cat_family', name: 'Family', url: '$_base/categories/family.m3u', description: 'Family-friendly', type: IptvSourceType.category),
    IptvSource(id: 'cat_general', name: 'General', url: '$_base/categories/general.m3u', description: 'General interest', type: IptvSourceType.category),
    IptvSource(id: 'cat_interactive', name: 'Interactive', url: '$_base/categories/interactive.m3u', description: 'Interactive channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_kids', name: 'Kids', url: '$_base/categories/kids.m3u', description: 'Children\'s channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_legislative', name: 'Legislative', url: '$_base/categories/legislative.m3u', description: 'Government & legislative', type: IptvSourceType.category),
    IptvSource(id: 'cat_lifestyle', name: 'Lifestyle', url: '$_base/categories/lifestyle.m3u', description: 'Lifestyle & living', type: IptvSourceType.category),
    IptvSource(id: 'cat_movies', name: 'Movies', url: '$_base/categories/movies.m3u', description: 'Movie channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_music', name: 'Music', url: '$_base/categories/music.m3u', description: 'Music channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_news', name: 'News', url: '$_base/categories/news.m3u', description: 'News channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_outdoor', name: 'Outdoor', url: '$_base/categories/outdoor.m3u', description: 'Outdoor & nature', type: IptvSourceType.category),
    IptvSource(id: 'cat_public', name: 'Public', url: '$_base/categories/public.m3u', description: 'Public broadcasting', type: IptvSourceType.category),
    IptvSource(id: 'cat_relax', name: 'Relax', url: '$_base/categories/relax.m3u', description: 'Relaxation & ambient', type: IptvSourceType.category),
    IptvSource(id: 'cat_religious', name: 'Religious', url: '$_base/categories/religious.m3u', description: 'Religious channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_science', name: 'Science', url: '$_base/categories/science.m3u', description: 'Science & technology', type: IptvSourceType.category),
    IptvSource(id: 'cat_series', name: 'Series', url: '$_base/categories/series.m3u', description: 'TV series', type: IptvSourceType.category),
    IptvSource(id: 'cat_shop', name: 'Shop', url: '$_base/categories/shop.m3u', description: 'Shopping channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_sports', name: 'Sports', url: '$_base/categories/sports.m3u', description: 'Sports channels', type: IptvSourceType.category),
    IptvSource(id: 'cat_travel', name: 'Travel', url: '$_base/categories/travel.m3u', description: 'Travel & tourism', type: IptvSourceType.category),
    IptvSource(id: 'cat_weather', name: 'Weather', url: '$_base/categories/weather.m3u', description: 'Weather channels', type: IptvSourceType.category),
  ];

  // ── Countries (50) ──

  static const byCountry = [
    // South Asia
    IptvSource(id: 'country_in', name: 'India', url: '$_base/countries/in.m3u', description: 'Indian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_pk', name: 'Pakistan', url: '$_base/countries/pk.m3u', description: 'Pakistani channels', type: IptvSourceType.country),
    IptvSource(id: 'country_bd', name: 'Bangladesh', url: '$_base/countries/bd.m3u', description: 'Bangladeshi channels', type: IptvSourceType.country),
    IptvSource(id: 'country_np', name: 'Nepal', url: '$_base/countries/np.m3u', description: 'Nepali channels', type: IptvSourceType.country),
    IptvSource(id: 'country_lk', name: 'Sri Lanka', url: '$_base/countries/lk.m3u', description: 'Sri Lankan channels', type: IptvSourceType.country),
    // Americas
    IptvSource(id: 'country_us', name: 'United States', url: '$_base/countries/us.m3u', description: 'US channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ca', name: 'Canada', url: '$_base/countries/ca.m3u', description: 'Canadian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_mx', name: 'Mexico', url: '$_base/countries/mx.m3u', description: 'Mexican channels', type: IptvSourceType.country),
    IptvSource(id: 'country_br', name: 'Brazil', url: '$_base/countries/br.m3u', description: 'Brazilian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ar', name: 'Argentina', url: '$_base/countries/ar.m3u', description: 'Argentine channels', type: IptvSourceType.country),
    IptvSource(id: 'country_co', name: 'Colombia', url: '$_base/countries/co.m3u', description: 'Colombian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_cl', name: 'Chile', url: '$_base/countries/cl.m3u', description: 'Chilean channels', type: IptvSourceType.country),
    // Europe
    IptvSource(id: 'country_gb', name: 'United Kingdom', url: '$_base/countries/gb.m3u', description: 'UK channels', type: IptvSourceType.country),
    IptvSource(id: 'country_de', name: 'Germany', url: '$_base/countries/de.m3u', description: 'German channels', type: IptvSourceType.country),
    IptvSource(id: 'country_fr', name: 'France', url: '$_base/countries/fr.m3u', description: 'French channels', type: IptvSourceType.country),
    IptvSource(id: 'country_es', name: 'Spain', url: '$_base/countries/es.m3u', description: 'Spanish channels', type: IptvSourceType.country),
    IptvSource(id: 'country_it', name: 'Italy', url: '$_base/countries/it.m3u', description: 'Italian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_pt', name: 'Portugal', url: '$_base/countries/pt.m3u', description: 'Portuguese channels', type: IptvSourceType.country),
    IptvSource(id: 'country_nl', name: 'Netherlands', url: '$_base/countries/nl.m3u', description: 'Dutch channels', type: IptvSourceType.country),
    IptvSource(id: 'country_pl', name: 'Poland', url: '$_base/countries/pl.m3u', description: 'Polish channels', type: IptvSourceType.country),
    IptvSource(id: 'country_se', name: 'Sweden', url: '$_base/countries/se.m3u', description: 'Swedish channels', type: IptvSourceType.country),
    IptvSource(id: 'country_no', name: 'Norway', url: '$_base/countries/no.m3u', description: 'Norwegian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_dk', name: 'Denmark', url: '$_base/countries/dk.m3u', description: 'Danish channels', type: IptvSourceType.country),
    IptvSource(id: 'country_fi', name: 'Finland', url: '$_base/countries/fi.m3u', description: 'Finnish channels', type: IptvSourceType.country),
    IptvSource(id: 'country_at', name: 'Austria', url: '$_base/countries/at.m3u', description: 'Austrian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ch', name: 'Switzerland', url: '$_base/countries/ch.m3u', description: 'Swiss channels', type: IptvSourceType.country),
    IptvSource(id: 'country_be', name: 'Belgium', url: '$_base/countries/be.m3u', description: 'Belgian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ie', name: 'Ireland', url: '$_base/countries/ie.m3u', description: 'Irish channels', type: IptvSourceType.country),
    IptvSource(id: 'country_gr', name: 'Greece', url: '$_base/countries/gr.m3u', description: 'Greek channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ro', name: 'Romania', url: '$_base/countries/ro.m3u', description: 'Romanian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_cz', name: 'Czech Republic', url: '$_base/countries/cz.m3u', description: 'Czech channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ua', name: 'Ukraine', url: '$_base/countries/ua.m3u', description: 'Ukrainian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ru', name: 'Russia', url: '$_base/countries/ru.m3u', description: 'Russian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_tr', name: 'Turkey', url: '$_base/countries/tr.m3u', description: 'Turkish channels', type: IptvSourceType.country),
    // East & Southeast Asia
    IptvSource(id: 'country_cn', name: 'China', url: '$_base/countries/cn.m3u', description: 'Chinese channels', type: IptvSourceType.country),
    IptvSource(id: 'country_jp', name: 'Japan', url: '$_base/countries/jp.m3u', description: 'Japanese channels', type: IptvSourceType.country),
    IptvSource(id: 'country_kr', name: 'South Korea', url: '$_base/countries/kr.m3u', description: 'Korean channels', type: IptvSourceType.country),
    IptvSource(id: 'country_hk', name: 'Hong Kong', url: '$_base/countries/hk.m3u', description: 'Hong Kong channels', type: IptvSourceType.country),
    IptvSource(id: 'country_tw', name: 'Taiwan', url: '$_base/countries/tw.m3u', description: 'Taiwanese channels', type: IptvSourceType.country),
    IptvSource(id: 'country_th', name: 'Thailand', url: '$_base/countries/th.m3u', description: 'Thai channels', type: IptvSourceType.country),
    IptvSource(id: 'country_vn', name: 'Vietnam', url: '$_base/countries/vn.m3u', description: 'Vietnamese channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ph', name: 'Philippines', url: '$_base/countries/ph.m3u', description: 'Filipino channels', type: IptvSourceType.country),
    IptvSource(id: 'country_my', name: 'Malaysia', url: '$_base/countries/my.m3u', description: 'Malaysian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_sg', name: 'Singapore', url: '$_base/countries/sg.m3u', description: 'Singaporean channels', type: IptvSourceType.country),
    IptvSource(id: 'country_id', name: 'Indonesia', url: '$_base/countries/id.m3u', description: 'Indonesian channels', type: IptvSourceType.country),
    // Middle East
    IptvSource(id: 'country_ae', name: 'UAE', url: '$_base/countries/ae.m3u', description: 'UAE channels', type: IptvSourceType.country),
    IptvSource(id: 'country_sa', name: 'Saudi Arabia', url: '$_base/countries/sa.m3u', description: 'Saudi channels', type: IptvSourceType.country),
    IptvSource(id: 'country_il', name: 'Israel', url: '$_base/countries/il.m3u', description: 'Israeli channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ir', name: 'Iran', url: '$_base/countries/ir.m3u', description: 'Iranian channels', type: IptvSourceType.country),
    // Oceania
    IptvSource(id: 'country_au', name: 'Australia', url: '$_base/countries/au.m3u', description: 'Australian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_nz', name: 'New Zealand', url: '$_base/countries/nz.m3u', description: 'New Zealand channels', type: IptvSourceType.country),
    // Africa
    IptvSource(id: 'country_ng', name: 'Nigeria', url: '$_base/countries/ng.m3u', description: 'Nigerian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_za', name: 'South Africa', url: '$_base/countries/za.m3u', description: 'South African channels', type: IptvSourceType.country),
    IptvSource(id: 'country_eg', name: 'Egypt', url: '$_base/countries/eg.m3u', description: 'Egyptian channels', type: IptvSourceType.country),
    IptvSource(id: 'country_ke', name: 'Kenya', url: '$_base/countries/ke.m3u', description: 'Kenyan channels', type: IptvSourceType.country),
  ];

  // ── Languages (40) ──

  static const byLanguage = [
    // Indian languages
    IptvSource(id: 'lang_hin', name: 'Hindi', url: '$_base/languages/hin.m3u', description: 'Hindi channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_tam', name: 'Tamil', url: '$_base/languages/tam.m3u', description: 'Tamil channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_tel', name: 'Telugu', url: '$_base/languages/tel.m3u', description: 'Telugu channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_ben', name: 'Bengali', url: '$_base/languages/ben.m3u', description: 'Bengali channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_mal', name: 'Malayalam', url: '$_base/languages/mal.m3u', description: 'Malayalam channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_kan', name: 'Kannada', url: '$_base/languages/kan.m3u', description: 'Kannada channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_mar', name: 'Marathi', url: '$_base/languages/mar.m3u', description: 'Marathi channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_guj', name: 'Gujarati', url: '$_base/languages/guj.m3u', description: 'Gujarati channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_pan', name: 'Punjabi', url: '$_base/languages/pan.m3u', description: 'Punjabi channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_urd', name: 'Urdu', url: '$_base/languages/urd.m3u', description: 'Urdu channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_nep', name: 'Nepali', url: '$_base/languages/nep.m3u', description: 'Nepali channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_sin', name: 'Sinhala', url: '$_base/languages/sin.m3u', description: 'Sinhala channels', type: IptvSourceType.language),
    // International
    IptvSource(id: 'lang_eng', name: 'English', url: '$_base/languages/eng.m3u', description: 'English channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_spa', name: 'Spanish', url: '$_base/languages/spa.m3u', description: 'Spanish channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_por', name: 'Portuguese', url: '$_base/languages/por.m3u', description: 'Portuguese channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_ara', name: 'Arabic', url: '$_base/languages/ara.m3u', description: 'Arabic channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_fra', name: 'French', url: '$_base/languages/fra.m3u', description: 'French channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_deu', name: 'German', url: '$_base/languages/deu.m3u', description: 'German channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_jpn', name: 'Japanese', url: '$_base/languages/jpn.m3u', description: 'Japanese channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_kor', name: 'Korean', url: '$_base/languages/kor.m3u', description: 'Korean channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_zho', name: 'Chinese', url: '$_base/languages/zho.m3u', description: 'Chinese channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_rus', name: 'Russian', url: '$_base/languages/rus.m3u', description: 'Russian channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_ita', name: 'Italian', url: '$_base/languages/ita.m3u', description: 'Italian channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_tur', name: 'Turkish', url: '$_base/languages/tur.m3u', description: 'Turkish channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_tha', name: 'Thai', url: '$_base/languages/tha.m3u', description: 'Thai channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_vie', name: 'Vietnamese', url: '$_base/languages/vie.m3u', description: 'Vietnamese channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_tgl', name: 'Filipino', url: '$_base/languages/tgl.m3u', description: 'Filipino channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_msa', name: 'Malay', url: '$_base/languages/msa.m3u', description: 'Malay channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_ind', name: 'Indonesian', url: '$_base/languages/ind.m3u', description: 'Indonesian channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_fas', name: 'Persian', url: '$_base/languages/fas.m3u', description: 'Persian channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_heb', name: 'Hebrew', url: '$_base/languages/heb.m3u', description: 'Hebrew channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_nld', name: 'Dutch', url: '$_base/languages/nld.m3u', description: 'Dutch channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_pol', name: 'Polish', url: '$_base/languages/pol.m3u', description: 'Polish channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_ukr', name: 'Ukrainian', url: '$_base/languages/ukr.m3u', description: 'Ukrainian channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_ron', name: 'Romanian', url: '$_base/languages/ron.m3u', description: 'Romanian channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_ell', name: 'Greek', url: '$_base/languages/ell.m3u', description: 'Greek channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_swe', name: 'Swedish', url: '$_base/languages/swe.m3u', description: 'Swedish channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_ces', name: 'Czech', url: '$_base/languages/ces.m3u', description: 'Czech channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_swa', name: 'Swahili', url: '$_base/languages/swa.m3u', description: 'Swahili channels', type: IptvSourceType.language),
    IptvSource(id: 'lang_cat', name: 'Catalan', url: '$_base/languages/cat.m3u', description: 'Catalan channels', type: IptvSourceType.language),
  ];

  // ── Regions (20) ──

  static const byRegion = [
    IptvSource(id: 'reg_ww', name: 'Worldwide', url: '$_base/regions/ww.m3u', description: 'All regions combined', type: IptvSourceType.region),
    IptvSource(id: 'reg_sas', name: 'South Asia', url: '$_base/regions/sas.m3u', description: 'India, Pakistan, Bangladesh...', type: IptvSourceType.region),
    IptvSource(id: 'reg_asia', name: 'Asia', url: '$_base/regions/asia.m3u', description: 'All Asian channels', type: IptvSourceType.region),
    IptvSource(id: 'reg_sea', name: 'Southeast Asia', url: '$_base/regions/sea.m3u', description: 'ASEAN + neighbors', type: IptvSourceType.region),
    IptvSource(id: 'reg_eas', name: 'East Asia', url: '$_base/regions/eas.m3u', description: 'China, Japan, Korea...', type: IptvSourceType.region),
    IptvSource(id: 'reg_eur', name: 'Europe', url: '$_base/regions/eur.m3u', description: 'All European channels', type: IptvSourceType.region),
    IptvSource(id: 'reg_eu', name: 'European Union', url: '$_base/regions/eu.m3u', description: 'EU member states', type: IptvSourceType.region),
    IptvSource(id: 'reg_nord', name: 'Nordic', url: '$_base/regions/nord.m3u', description: 'Scandinavia & Finland', type: IptvSourceType.region),
    IptvSource(id: 'reg_nam', name: 'North America', url: '$_base/regions/nam.m3u', description: 'US, Canada, Mexico', type: IptvSourceType.region),
    IptvSource(id: 'reg_latam', name: 'Latin America', url: '$_base/regions/latam.m3u', description: 'Central & South America', type: IptvSourceType.region),
    IptvSource(id: 'reg_southam', name: 'South America', url: '$_base/regions/southam.m3u', description: 'South American channels', type: IptvSourceType.region),
    IptvSource(id: 'reg_carib', name: 'Caribbean', url: '$_base/regions/carib.m3u', description: 'Caribbean islands', type: IptvSourceType.region),
    IptvSource(id: 'reg_mena', name: 'Middle East & N. Africa', url: '$_base/regions/mena.m3u', description: 'MENA region', type: IptvSourceType.region),
    IptvSource(id: 'reg_arab', name: 'Arab World', url: '$_base/regions/arab.m3u', description: 'Arabic-speaking nations', type: IptvSourceType.region),
    IptvSource(id: 'reg_gcc', name: 'Gulf States (GCC)', url: '$_base/regions/gcc.m3u', description: 'UAE, Saudi, Qatar...', type: IptvSourceType.region),
    IptvSource(id: 'reg_afr', name: 'Africa', url: '$_base/regions/afr.m3u', description: 'All African channels', type: IptvSourceType.region),
    IptvSource(id: 'reg_ssa', name: 'Sub-Saharan Africa', url: '$_base/regions/ssa.m3u', description: 'Sub-Saharan channels', type: IptvSourceType.region),
    IptvSource(id: 'reg_oce', name: 'Oceania', url: '$_base/regions/oce.m3u', description: 'Australia, NZ, Pacific', type: IptvSourceType.region),
    IptvSource(id: 'reg_cis', name: 'CIS', url: '$_base/regions/cis.m3u', description: 'Russia & ex-Soviet states', type: IptvSourceType.region),
    IptvSource(id: 'reg_balkan', name: 'Balkans', url: '$_base/regions/balkan.m3u', description: 'Balkan nations', type: IptvSourceType.region),
  ];

  /// Every source in the catalog, flattened.
  static List<IptvSource> get all => [
        allChannels,
        ...community,
        ...byCategory,
        ...byCountry,
        ...byLanguage,
        ...byRegion,
      ];

  /// Look up a source by its id.
  static IptvSource? findById(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Search sources by name (case-insensitive substring).
  static List<IptvSource> search(String query) {
    if (query.isEmpty) return all;
    final q = query.toLowerCase();
    return all.where((s) => s.name.toLowerCase().contains(q)).toList();
  }
}
