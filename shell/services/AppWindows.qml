pragma Singleton

import Quickshell
import QtQuick

// Estado de las aplicaciones integradas (una ventana de cada). Todas se abren desde aquí,
// de modo que Finder, Spotlight, el Escritorio y el Dock comparten el mismo mecanismo.
Singleton {
    property bool finderOpen: false
    property string finderPath: ""

    property bool galleryOpen: false
    property string galleryFile: ""      // imagen/vídeo a mostrar; "" = cuadrícula

    property bool pdfOpen: false
    property string pdfFile: ""

    property bool notesOpen: false
    property string notesFile: ""

    property bool shortcutsOpen: false
    property bool calcOpen: false
    property bool clockOpen: false
    property bool emojiOpen: false
    property bool fontsOpen: false
    property bool disksOpen: false
    property bool wallpapersOpen: false

    property bool quickLookOpen: false
    property string quickLookFile: ""

    function openFinder(path) {
        if (path) finderPath = path;
        finderOpen = true;
    }
    function openGallery(file) { galleryFile = file || ""; galleryOpen = true }
    function openPdf(file) { pdfFile = file; pdfOpen = true }
    function openNotes(file) { notesFile = file || ""; notesOpen = true }
    function openShortcuts() { shortcutsOpen = true }

    function quickLook(file) {
        if (quickLookOpen && quickLookFile === file) { quickLookOpen = false; return; }
        quickLookFile = file;
        quickLookOpen = true;
    }
}
