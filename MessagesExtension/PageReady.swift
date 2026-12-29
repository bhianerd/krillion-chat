/// Page script that says when the game is on screen. The web view's own "loading" also waits for every
/// ad and tracker on the page, which can take forever.
enum PageReady {
    static let source = """
    (function () {
      function post() { try { window.webkit.messageHandlers.shared.postMessage({ ready: true }); } catch (e) {} }
      var timer = setInterval(function () {
        try {
          if (document.body && document.body.innerText.trim().length > 20) { clearInterval(timer); post(); }
        } catch (e) {}
      }, 300);
      window.addEventListener('pageshow', function (e) { if (e.persisted) post(); });
    })();
    """
}
