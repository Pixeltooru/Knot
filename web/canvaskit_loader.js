// CanvasKit Loader - Handles offline CanvasKit loading
// This prevents Flutter from trying to load CanvasKit from CDN

(function() {
  'use strict';
  
  // Override the CanvasKit loading to use local version or fallback to HTML renderer
  if (window.flutterCanvasKitUrl === undefined) {
    // Try to load from local path first
    window.flutterCanvasKitUrl = 'canvaskit/canvaskit.js';
  }
  
  // Fallback to HTML renderer if CanvasKit fails to load
  window.addEventListener('error', function(event) {
    if (event.filename && event.filename.includes('canvaskit')) {
      console.warn('CanvasKit failed to load, using HTML renderer');
      // Force HTML renderer
      if (window.flutterConfiguration) {
        window.flutterConfiguration.renderer = 'html';
      }
    }
  }, true);
})();
