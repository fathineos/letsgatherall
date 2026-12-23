Rails.application.routes.draw do
  root "home#index"

  resource :session, only: %i[ new create destroy ]
  resources :users, only: :create
  get "sign_up", to: "users#new", as: :new_user
  get "sign_in", to: "sessions#new"
  resources :passwords, param: :token, only: %i[ new create edit update ]
  resources :events, except: :index do
    get "invitee_search", to: "invitee_searches#index"
    resources :invitations, only: %i[ create destroy ] do
      post :resend, on: :member
    end
    get "administrator_search", to: "administrator_searches#index"
    resources :administrators, only: %i[ create destroy ]
    resources :messages, only: :create
    resources :teams, only: :create
  end
  resources :rsvps, param: :token, only: %i[ show update ]
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
