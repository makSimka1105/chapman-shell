import QtQuick
import "Demo.js" as Data

QtObject {
    function fixture(variant) {
        return Data.demoState(variant);
    }

    function variants() {
        return Data.variants();
    }
}