import Foundation

// CSS для страницы. Селекторы YouTube меняются — при поломке правь здесь.
// Верхняя панель сайта скрыта (visibility), место под неё остаётся:
// там лежат нативные стеклянные кнопки приложения.
enum Styles {
    static let css = """
    :root{color-scheme:dark;--bg:#07080c;--card:#10121a}
    html,body{background:var(--bg)!important}
    *{text-shadow:none!important;-webkit-tap-highlight-color:transparent}

    ytm-mobile-topbar-renderer{visibility:hidden!important}
    ytm-home-logo,ytm-logo,.mobile-topbar-logo{display:none!important}
    ytm-pivot-bar-renderer,ytm-mealbar-promo-renderer,ytm-reel-player-header-renderer{display:none!important}
    ytm-chip-cloud-renderer{background:var(--bg)!important}

    ytm-rich-item-renderer,ytm-video-with-context-renderer,ytm-compact-video-renderer{
      content-visibility:auto;contain-intrinsic-size:auto 280px}
    ytm-video-with-context-renderer,ytm-rich-item-renderer{
      background:var(--card)!important;border-radius:20px!important;overflow:hidden;margin:10px 8px!important}
    .video-thumbnail-container-large,.media-item-thumbnail-container,ytm-thumbnail-cover{border-radius:0!important}

    /* стеклянные кнопки: лайк, комменты, поделиться, чипы и т.д. */
    .yt-spec-button-shape-next,.ytChipShapeChip,ytm-reel-player-overlay-renderer button{
      background:rgba(255,255,255,.10)!important;
      -webkit-backdrop-filter:blur(12px) saturate(160%);backdrop-filter:blur(12px) saturate(160%);
      border:1px solid rgba(255,255,255,.22)!important;
      box-shadow:inset 0 1px 0 rgba(255,255,255,.35),0 4px 14px rgba(0,0,0,.25)!important;
      color:#fff!important}
    """

    static let js = """
    (function(){
      var s=document.createElement('style');
      s.textContent=`\(css)`;
      (document.head||document.documentElement).appendChild(s);
    })();
    """
}
