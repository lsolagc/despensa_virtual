Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # The app installs on the phone as a PWA; the service worker keeps the
  # Shopping List readable offline and shows the offline page elsewhere.
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "offline" => "offline#show"

  resources :products, except: :destroy do
    resources :batches, only: %i[ new create ]
    resources :consumptions, only: %i[ new create ]
  end
  resources :batches, only: %i[ edit update destroy ] do
    resource :discard, only: :create
  end
  resource :product_lookup, only: :show
  resource :consumption_lookup, only: :show
  resource :barcode_reading, only: :create
  resources :receipts, only: %i[ new create show update ] do
    resource :restock, only: %i[ new create ], controller: "receipt_restocks"
  end
  resource :settings, only: %i[ edit update ]
  resource :push_subscription, only: %i[ create destroy ]
  resource :shopping_list, only: :show
  resources :shopping_list_items, only: %i[ create destroy ] do
    resource :purchase, only: %i[ create destroy ]
  end
  resource :bought_shopping_list_items, only: :destroy

  root "home#show"
end
