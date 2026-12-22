# The weekly notification on the phone telling the user what is on the
# Shopping List, so they plan a trip to the market.
module MarketReminder
  extend self

  Notification = Data.define(:title, :body, :url)

  # Sends the notification to a device, see WebPushDelivery.
  attr_writer :delivery

  def delivery
    @delivery ||= WebPushDelivery.new
  end

  def send_if_due(now = Time.current)
    settings = Settings.current
    return unless due?(settings, now) && claim_week(settings, now.to_date)

    items = ShoppingListItem.pending.count
    return if items.zero?

    notification = Notification.new(
      title: I18n.t("market_reminder.notification.title"),
      body: I18n.t("market_reminder.notification.body", count: items),
      url: Rails.application.routes.url_helpers.shopping_list_path
    )
    PushSubscription.order(:id).each { |subscription| deliver(subscription, notification) }
  end

  private
    # This week's reminder is already claimed, so an error is logged instead
    # of raised: a retry would not send it, and the other devices should
    # still get theirs.
    def deliver(subscription, notification)
      subscription.destroy if delivery.deliver(subscription, notification) == :gone
    rescue => error
      Rails.logger.error "Market Reminder not delivered to #{URI(subscription.endpoint).host}: #{error.class}: #{error.message}"
      Rails.error.report(error, handled: true)
    end

    def due?(settings, now)
      now.wday == settings.market_reminder_weekday && now >= now.change(**time_of_day(settings))
    end

    # Marks +today+ as the day of this week's Market Reminder, unless one went
    # out in the last 6 days. The job runs every minute and the user may move
    # the reminder after it went out, but there is at most one a week.
    def claim_week(settings, today)
      Settings.where(id: settings.id)
        .where("last_market_reminder_on IS NULL OR last_market_reminder_on <= ?", today - 7)
        .update_all(last_market_reminder_on: today) == 1
    end

    def time_of_day(settings)
      hour, min = settings.market_reminder_time.split(":").map(&:to_i)
      { hour:, min: }
    end
end
