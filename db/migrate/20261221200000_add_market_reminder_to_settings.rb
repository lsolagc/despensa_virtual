class AddMarketReminderToSettings < ActiveRecord::Migration[8.1]
  def change
    # Weekday as in Date#wday (0 is Sunday) and time of day as "HH:MM", in the
    # app's time zone. Saturday morning by default.
    add_column :settings, :market_reminder_weekday, :integer, default: 6, null: false
    add_column :settings, :market_reminder_time, :string, default: "09:00", null: false
    # The last day a Market Reminder was due, whether it was sent or skipped.
    add_column :settings, :last_market_reminder_on, :date
  end
end
