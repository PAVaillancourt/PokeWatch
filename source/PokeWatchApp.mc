using Toybox.Application;
using Toybox.WatchUi;

class PokeWatchApp extends Application.AppBase {

    var pokeView;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
    }

    function onStop(state) {
    }

    function getInitialView() {
        pokeView = new PokeWatchView();
        return [ pokeView ];
    }

    // New app settings have been received so trigger a UI update
    function onSettingsChanged() {
        if (pokeView != null) {
            pokeView.onSettingsChanged();
        }
        WatchUi.requestUpdate();
    }
}
