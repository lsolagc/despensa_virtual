# Throws a Batch away, usually because it expired.
class DiscardsController < ApplicationController
  def create
    batch = Batch.find(params.expect(:batch_id))
    Pantry.discard(batch)
    redirect_to batch.product, notice: t(".discarded"), status: :see_other
  end
end
