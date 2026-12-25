Rails.application.routes.draw do
  resource :session do
    post :guest, action: :sign_in_as_guest
  end
  resource :guest_fake_data, only: :create
  resources :passwords, param: :token
  namespace :api, defaults: { format: :json } do
    resources :domain_events, only: [ :index ]
  end
  resources :accounts, only: [ :index, :new, :create, :show ] do
    resource :import, only: :create
    resources :entries, only: [ :create ] do
      post :reverse, on: :member
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#show"
end
