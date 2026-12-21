# Saves and forgets the devices that receive the Market Reminder. The
# settings page talks to it with the browser's PushSubscription as JSON.
class PushSubscriptionsController < ApplicationController
  def create
    subscription = PushSubscription.find_or_initialize_by(endpoint: subscription_params[:endpoint])

    if subscription.update(p256dh_key: subscription_params.dig(:keys, :p256dh), auth_key: subscription_params.dig(:keys, :auth))
      head :created
    else
      head :unprocessable_content
    end
  end

  def destroy
    PushSubscription.where(endpoint: params.expect(:endpoint)).destroy_all
    head :no_content
  end

  private
    def subscription_params
      params.expect(push_subscription: [ :endpoint, keys: %i[ p256dh auth ] ])
    end
end
