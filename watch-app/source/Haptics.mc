import Toybox.Attention;
import Toybox.Lang;

module Haptics {
    function tapTick() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(45, 25)]);
        }
    }

    function confirmSaved() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([
                new Attention.VibeProfile(80, 60),
                new Attention.VibeProfile(0, 60),
                new Attention.VibeProfile(100, 110)
            ]);
        }
    }

    function confirmSynced() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(60, 50)]);
        }
    }

    function errorBuzz() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([
                new Attention.VibeProfile(70, 40),
                new Attention.VibeProfile(0, 40),
                new Attention.VibeProfile(70, 40)
            ]);
        }
    }
}
