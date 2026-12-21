# The Products the household plans to buy next. Suggested Items are kept in
# sync by the Pantry; the user adds Manual Items and marks items as bought.
module ShoppingList
  extend self

  # Every item, alphabetically, Suggested and Manual together.
  def items
    ShoppingListItem.includes(product: { picture_attachment: :blob })
      .sort_by { |item| [ Product.searchable(item.name), item.id ] }
  end

  # Adds a Manual Item, for a +product+ or free text +name+. Text that is
  # exactly one Product's name, ignoring case and accents, means that Product.
  def add(product: nil, name: nil)
    product ||= product_named(name)
    ShoppingListItem.create(product: product, name: (name unless product))
  end

  # Removes a Manual Item. A Suggested Item stays while its Product is
  # Running Low, until it is bought, so this returns false for it.
  def remove(item)
    return false if item.suggested?

    item.destroy
  end

  def mark_bought(item)
    item.update(bought_at: Time.current)
  end

  def unmark_bought(item)
    item.update(bought_at: nil)
  end

  # Takes the bought items off the list, so the next one starts clean. A
  # Product bought but still Running Low comes back as a Suggested Item.
  def clear_bought
    ShoppingListItem.transaction do
      bought = ShoppingListItem.bought
      products = Product.where(id: bought.select(:product_id)).to_a
      bought.delete_all
      products.each { |product| sync(product) }
    end
  end

  # Puts a Running Low +product+ on the list as a Suggested Item, unless it
  # is already there, and takes the Suggested Item off again if the Stock
  # recovered before it was bought.
  def sync(product)
    items = ShoppingListItem.where(product: product)

    if Pantry.running_low?(product)
      items.create!(suggested: true) unless items.exists?
    else
      items.suggested.pending.delete_all
    end
  end

  private
    def product_named(name)
      products = Product.where(searchable_name: Product.searchable(name)).limit(2).to_a
      products.first if products.one?
    end
end
