import Toybox.Graphics;
import Toybox.Lang;

module Fonts {
    // A scalable system font when the device has it, otherwise the given built-in font.
    function vector(face as String, size as Number, fallback as Graphics.FontType) as Graphics.FontType {
        if (Graphics has :getVectorFont) {
            try {
                var f = Graphics.getVectorFont({:face => [face, "RobotoRegular"], :size => size});
                if (f != null) {
                    return f;
                }
            } catch (e) {
            }
        }
        return fallback;
    }
}
