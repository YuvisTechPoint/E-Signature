// Platform View Registry for Image Cropper Web Compatibility
(function() {
  'use strict';
  
  // Check if platformViewRegistry already exists
  if (typeof window.ui !== 'undefined' && window.ui.platformViewRegistry) {
    return; // Already exists, no need to create
  }
  
  // Create ui object if it doesn't exist
  if (typeof window.ui === 'undefined') {
    window.ui = {};
  }
  
  // Create platformViewRegistry
  window.ui.platformViewRegistry = {
    registerViewFactory: function(viewType, viewFactory) {
      console.log('Registering view factory for:', viewType);
      // Store the factory for later use
      this._factories = this._factories || {};
      this._factories[viewType] = viewFactory;
    },
    
    registerViewType: function(viewType, viewClass) {
      console.log('Registering view type for:', viewType);
      // Store the view class for later use
      this._viewTypes = this._viewTypes || {};
      this._viewTypes[viewType] = viewClass;
    },
    
    getViewFactory: function(viewType) {
      return this._factories ? this._factories[viewType] : null;
    },
    
    getViewType: function(viewType) {
      return this._viewTypes ? this._viewTypes[viewType] : null;
    }
  };
  
  console.log('Platform view registry initialized for web compatibility');
})();
