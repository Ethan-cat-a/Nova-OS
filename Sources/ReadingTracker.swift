import WebKit

enum ReadingTracker {
    static let handler = "vaeltrioReading"
    static let disabledKey = "Vaeltrio.continuityDisabled"
    static let script = WKUserScript(source: #"""
    (() => {
      if (!['http:', 'https:'].includes(location.protocol) || location.hash) return;
      const videoPage = () => ['www.youtube.com','youtube.com','m.youtube.com'].includes(location.hostname)
        && location.pathname === '/watch' && new URL(location.href).searchParams.has('v');
      const range = () => document.scrollingElement.scrollHeight - innerHeight;
      let timer, lastTime = -1, interacted = false, moved = false;
      const safe = () => !document.querySelector('input[type=password],[contenteditable=true]') && !document.designMode.match(/on/i);
      const report = (fraction, seconds) => {
        if (!Number.isFinite(fraction) || !safe()) return;
        window.webkit.messageHandlers.vaeltrioReading.postMessage({
          address:location.href, fraction:Math.min(1,Math.max(0,fraction)), seconds
        });
      };
      function saveReading() {
        clearTimeout(timer);
        if (moved && !videoPage() && range() > 500 && document.querySelector('article,main,[role=main],p+p')) {
          moved = false;
          report(scrollY/range(), null);
        }
      }
      for (const event of ['pointerdown','wheel','keydown','touchstart']) {
        addEventListener(event, () => { interacted = true }, {capture:true, passive:true, once:true});
      }
      addEventListener('scroll', () => {
        if (videoPage()) return;
        moved = true;
        clearTimeout(timer);
        timer = setTimeout(saveReading, 320);
      }, {passive:true});
      document.addEventListener('visibilitychange', () => { if (document.hidden) saveReading() });
      addEventListener('pagehide', saveReading);
      function saveVideo(event) {
        const v = event.target;
        if (!videoPage() || !(v instanceof HTMLVideoElement) || !Number.isFinite(v.duration) ||
            v.duration < 30 || document.querySelector('.ad-showing') || v.currentTime < 1) return;
        if (event.type === 'timeupdate' && Math.abs(v.currentTime - lastTime) < 8) return;
        lastTime = v.currentTime;
        report(v.currentTime/v.duration, v.currentTime);
      }
      for (const event of ['timeupdate','pause','ended']) document.addEventListener(event,saveVideo,true);
      globalThis.restoreVaeltrioPosition = (address, fraction, seconds) => {
        let remaining = 24;
        function attempt() {
          if (interacted || location.href !== address || !safe() || --remaining < 0) return;
          if (seconds > 0 && videoPage()) {
            const v = document.querySelector('video');
            if (v && v.readyState && Number.isFinite(v.duration) && !document.querySelector('.ad-showing')) {
              if (seconds < v.duration - 2 && v.currentTime < 4 && Math.abs(seconds/v.duration - fraction) < .03)
                v.currentTime = seconds;
              return;
            }
          } else if (!videoPage() && range() > 500) {
            if (scrollY < 4) scrollTo({top:Math.round(range()*fraction),behavior:'instant'});
            return;
          }
          setTimeout(attempt,250);
        }
        attempt();
      };
    })();
    """#, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .defaultClient)

    @MainActor static func install(in controller: WKUserContentController, handler receiver: WKScriptMessageHandler) {
        controller.add(receiver, contentWorld: .defaultClient, name: handler)
        controller.addUserScript(script)
    }

    @MainActor static func restore(_ mark: ReadingMark, in view: WKWebView) {
        guard mark.valid, view.url?.absoluteString == mark.address else { return }
        view.callAsyncJavaScript("globalThis.restoreVaeltrioPosition?.(address,fraction,seconds)",
                                 arguments: ["address":mark.address, "fraction":mark.fraction, "seconds":mark.seconds ?? 0],
                                 in: nil, in: .defaultClient, completionHandler: nil)
    }
}
