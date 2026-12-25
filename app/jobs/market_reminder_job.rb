# Runs every minute (config/recurring.yml) and sends the Market Reminder when
# it is due.
class MarketReminderJob < ApplicationJob
  def perform
    MarketReminder.send_if_due
  end
end
