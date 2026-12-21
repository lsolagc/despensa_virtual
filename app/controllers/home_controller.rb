class HomeController < ApplicationController
  def show
    @expiry_warning_window = Settings.current.expiry_warning_window
    @running_low = Pantry.running_low
    @expiring_soon = Pantry.expiring_soon(window: @expiry_warning_window)
    @expired = Pantry.expired
  end
end
