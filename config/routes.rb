Rails.application.routes.draw do
  # Accounts
  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]
  resource :account, only: %i[edit update destroy]
  get "find" => "finds#show", as: :find
  get "about" => "pages#about", as: :about
  get "guide" => "pages#guide", as: :guide
  get "counter" => "pages#counter", as: :counter
  get "stats" => "stats#show", as: :stats
  get "support" => "support#show", as: :support
  post "support/send_reset" => "support#send_reset", as: :support_send_reset
  # Shareable home page address (always shows the landing page, even when signed in)
  get "welcome" => "pages#home", as: :welcome
  get "terms" => "pages#terms", as: :terms
  get "privacy" => "pages#privacy", as: :privacy
  resource :contact, only: %i[new create]
  resources :journal_entries, path: "journal", except: %i[show new]
  resources :passwords, param: :token, only: %i[new create edit update]

  # Pilgrim's own lists (signed in)
  resources :dua_lists, path: "lists" do
    member do
      get :tawaf
      patch :close
      patch :reopen
    end
    resources :notes, only: %i[destroy]
    resources :list_memberships, only: %i[create destroy], path: "co-pilgrims"
    resources :dua_requests, only: %i[create destroy], path: "duas" do
      member do
        patch :complete
        patch :undo
        patch :hide
      end
    end
  end

  # Public share link — anyone with the link can submit, no account needed
  get  "d/:slug"        => "submissions#new",    as: :share
  post "d/:slug"        => "submissions#create"
  get  "d/:slug/thanks" => "submissions#thanks", as: :share_thanks
  post "d/:slug/notes"  => "notes#create",       as: :share_notes

  # PWA (installable + offline tawaf mode)
  get "manifest"       => "rails/pwa#manifest",       as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  get "up" => "rails/health#show", as: :rails_health_check

  root "pages#home"
end
