class UsersController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  before_action :redirect_if_authenticated

  def new
    @user = User.new
  end

  def create
    @user = User.register(user_params)

    if @user.errors.empty?
      start_new_session_for @user
      redirect_to root_path, notice: "Welcome, #{@user.name}!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def user_params
      params.expect(user: %i[ username name email phone password password_confirmation ])
    end

    def redirect_if_authenticated
      redirect_to root_path if authenticated?
    end
end
