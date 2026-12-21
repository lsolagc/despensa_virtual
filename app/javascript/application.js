// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// Keeps the Shopping List on the phone for the market, see service-worker.js.
if ("serviceWorker" in navigator) navigator.serviceWorker.register("/service-worker.js")
