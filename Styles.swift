import Foundation

// Лёгкий CSS: без теней и размытия на странице (дорого для GPU),
// content-visibility пропускает рендер карточек вне экрана.
// Селекторы YouTube меняются — при поломке правь здесь.
enum Styles {
    static let css = """
    :root{color-scheme:dark;--bg:#07080c;--card:#10121a}
    html,body{background:var(--bg)!important}
    *{box-shadow:none!important;text-shadow:none!important;-webkit-tap-highlight-color:transparent}
    ytm-pivot-bar-renderer{display:none!important}
    ytm-mobile-topbar-renderer,ytm-chip-cloud-renderer{background:var(--bg)!important}
    ytm-rich-item-renderer,ytm-video-with-context-renderer,ytm-compact-video-renderer{
      content-visibility:auto;contain-intrinsic-size:auto 280px}
    ytm-video-with-context-renderer,ytm-rich-item-renderer{
      background:var(--card)!important;border-radius:20px!important;overflow:hidden;margin:10px 8px!important}
    .video-thumbnail-container-large,.media-item-thumbnail-container,ytm-thumbnail-cover{border-radius:0!important}
    """

    static let js = """
    (function(){
      var s=document.createElement('style');
      s.textContent=`\(css)`;
      (document.head||document.documentElement).appendChild(s);
    })();
    """
}
