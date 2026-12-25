class ProductsController < ApplicationController
  before_action :set_product, only: %i[ show edit update ]

  def index
    @search = params[:q]
    @products = Pantry.products(search: @search)
  end

  def show
    @batches = Pantry.batches_of(@product)
    @stock = Pantry.stock_of(@product)
    @prices = ReceiptItem.prices_of(@product).limit(20)
  end

  def new
    @product = Product.new
  end

  def create
    @product = Product.new(product_params)

    if @product.save
      redirect_to new_product_batch_path(@product), notice: t(".created")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @product.update(product_params)
      redirect_to @product, notice: t(".updated")
    else
      render :edit, status: :unprocessable_content
    end
  end

  private
    def set_product
      @product = Product.find(params.expect(:id))
    end

    def product_params
      params.expect(product: %i[ name brand barcode package_size minimum_stock picture source ])
    end
end
