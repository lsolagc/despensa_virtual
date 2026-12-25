require "test_helper"

class MarketReminderJobTest < ActiveJob::TestCase
  # Stands in for the push service: records what each device would show.
  class FakePushDelivery
    attr_reader :notifications

    def initialize
      @notifications = []
    end

    # Endpoints the push service answers 404/410 for, or can't be reached at.
    attr_accessor :gone, :unreachable

    def deliver(subscription, notification)
      return :gone if gone&.include?(subscription.endpoint)
      raise Errno::ECONNREFUSED if unreachable&.include?(subscription.endpoint)

      @notifications << [ subscription.endpoint, notification ]
      :delivered
    end
  end

  # 2026-12-26 is a Saturday.
  SATURDAY = Date.new(2026, 12, 26)

  setup do
    @delivery = FakePushDelivery.new
    @previous_delivery = MarketReminder.delivery
    MarketReminder.delivery = @delivery

    Settings.current.update!(market_reminder_weekday: SATURDAY.wday, market_reminder_time: "09:30")
    @phone = PushSubscription.create!(endpoint: "https://fcm.googleapis.com/fcm/send/phone", p256dh_key: "p256dh", auth_key: "auth")
  end

  teardown do
    MarketReminder.delivery = @previous_delivery
  end

  test "on the chosen weekday and time every device is told how many items are on the Shopping List" do
    ShoppingList.add(name: "Pão francês")
    ShoppingList.add(name: "Leite")
    tablet = PushSubscription.create!(endpoint: "https://fcm.googleapis.com/fcm/send/tablet", p256dh_key: "p256dh", auth_key: "auth")

    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }

    reminder = MarketReminder::Notification.new(title: "Lembrete de mercado", body: "2 itens na lista de compras.", url: "/shopping_list")
    assert_equal [ [ @phone.endpoint, reminder ], [ tablet.endpoint, reminder ] ], @delivery.notifications
  end

  test "nothing is sent before the chosen time or on another weekday" do
    ShoppingList.add(name: "Pão francês")

    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 29)) { MarketReminderJob.perform_now }
    travel_to((SATURDAY - 1).in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }
    travel_to((SATURDAY + 1).in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }

    assert_empty @delivery.notifications
  end

  test "the job runs every minute but the Market Reminder goes out once a week" do
    ShoppingList.add(name: "Pão francês")

    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }
    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 31)) { MarketReminderJob.perform_now }
    assert_equal 1, @delivery.notifications.size

    travel_to((SATURDAY + 7).in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }
    assert_equal 2, @delivery.notifications.size
  end

  test "moving the Market Reminder after it went out waits for the next week" do
    ShoppingList.add(name: "Pão francês")
    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }

    Settings.current.update!(market_reminder_time: "18:00")
    travel_to(SATURDAY.in_time_zone.change(hour: 18)) { MarketReminderJob.perform_now }
    Settings.current.update!(market_reminder_weekday: (SATURDAY + 6).wday)
    travel_to((SATURDAY + 6).in_time_zone.change(hour: 18)) { MarketReminderJob.perform_now }
    assert_equal 1, @delivery.notifications.size

    travel_to((SATURDAY + 13).in_time_zone.change(hour: 18)) { MarketReminderJob.perform_now }
    assert_equal 2, @delivery.notifications.size
  end

  test "no Market Reminder when the Shopping List is empty or everything on it is bought" do
    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }

    ShoppingList.mark_bought(ShoppingList.add(name: "Pão francês"))
    travel_to((SATURDAY + 7).in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }

    assert_empty @delivery.notifications
  end

  test "items added after an empty list was skipped wait for the next week" do
    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }
    ShoppingList.add(name: "Pão francês")
    travel_to(SATURDAY.in_time_zone.change(hour: 21)) { MarketReminderJob.perform_now }

    assert_empty @delivery.notifications
  end

  test "one item is counted in the singular, and bought items are left out" do
    ShoppingList.add(name: "Pão francês")
    ShoppingList.mark_bought(ShoppingList.add(name: "Leite"))

    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }

    assert_equal [ "1 item na lista de compras." ], @delivery.notifications.map { |_, notification| notification.body }
  end

  test "with the server off at the chosen time, the Market Reminder goes out when it is back that same day" do
    ShoppingList.add(name: "Pão francês")

    travel_to(SATURDAY.in_time_zone.change(hour: 14)) { MarketReminderJob.perform_now }
    assert_equal 1, @delivery.notifications.size

    travel_to((SATURDAY + 8).in_time_zone.change(hour: 8)) { MarketReminderJob.perform_now }
    assert_equal 1, @delivery.notifications.size
  end

  test "a device the push service no longer knows stops being reminded" do
    ShoppingList.add(name: "Pão francês")
    @delivery.gone = [ @phone.endpoint ]

    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }

    assert_empty PushSubscription.all
  end

  test "a device that can't be reached does not keep the others from being reminded" do
    ShoppingList.add(name: "Pão francês")
    tablet = PushSubscription.create!(endpoint: "https://fcm.googleapis.com/fcm/send/tablet", p256dh_key: "p256dh", auth_key: "auth")
    @delivery.unreachable = [ @phone.endpoint ]

    travel_to(SATURDAY.in_time_zone.change(hour: 9, min: 30)) { MarketReminderJob.perform_now }

    assert_equal [ tablet.endpoint ], @delivery.notifications.map(&:first)
    assert_equal [ @phone, tablet ], PushSubscription.order(:id).to_a
  end
end
