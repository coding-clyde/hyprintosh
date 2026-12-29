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

    // La ruta o el archivo se vacían antes de ponerlos: así pedir otra vez lo mismo también
    // avisa a la ventana, que mientras tanto puede haber ido a otro sitio.
    // Windows.present() la trae al frente si ya existía.
    function openFinder(path) {
        if (path) { finderPath = ""; finderPath = path; }
        finderOpen = true;
        Windows.present("Finder");
    }
    function openGallery(file) { galleryFile = ""; galleryFile = file || ""; galleryOpen = true; Windows.present("Galería") }
    function openPdf(file) { pdfFile = file; pdfOpen = true; Windows.present("Visor") }
    function openNotes(file) { notesFile = ""; notesFile = file || ""; notesOpen = true; Windows.present("Notas") }
    function openShortcuts() { shortcutsOpen = true; Windows.present("Atajos") }
    function openCalc() { calcOpen = true; Windows.present("Calculadora") }
    function openClock() { clockOpen = true; Windows.present("Reloj") }
    function openEmoji() { emojiOpen = true; Windows.present("Emoji") }
    function openFonts() { fontsOpen = true; Windows.present("Fuentes") }
    function openDisks() { disksOpen = true; Windows.present("Discos") }
    function openWallpapers() { wallpapersOpen = true; Windows.present("Fondos") }

    function quickLook(file) {
        if (quickLookOpen && quickLookFile === file) { quickLookOpen = false; return; }
        quickLookFile = file;
        quickLookOpen = true;
    }
}
