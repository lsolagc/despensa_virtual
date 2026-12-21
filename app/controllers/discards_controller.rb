# Throws a Batch away, usually because it expired.
class DiscardsController < ApplicationController
  def create
    batch = Batch.find(params.expect(:batch_id))
    Pantry.discard(batch)
    redirect_to batch.product, notice: "Lote descartado.", status: :see_other
  end
end
