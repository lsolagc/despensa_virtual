class SettingsController < ApplicationController
  before_action :set_settings

  def edit
  end

  def update
    if @settings.update(settings_params)
      redirect_to edit_settings_path, notice: "Ajustes salvos."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private
    def set_settings
      @settings = Settings.current
    end

    def settings_params
      params.expect(settings: %i[ expiry_warning_window market_reminder_weekday market_reminder_time ])
    end
end
