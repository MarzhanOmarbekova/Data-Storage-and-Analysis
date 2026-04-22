use my_store;

db.products.drop();
db.orders.drop();

// 2.1
db.products.insertMany([
{
  _id: 1,
  name: "Wireless Headphones",
  price: 89.99,
  category: "Electronics",
  tags: ["audio", "wireless"],
  stock: 25
},
{
  _id: 2,
  name: "Smart Watch",
  price: 120,
  category: "Electronics",
  tags: ["wearable", "fitness"],
  stock: 15
},
{
  _id: 3,
  name: "Laptop",
  price: 900,
  category: "Electronics",
  tags: ["computer"],
  stock: 8
},
{
  _id: 4,
  name: "Desk Chair",
  price: 150,
  category: "Furniture",
  tags: ["office"],
  stock: 12
},
{
  _id: 5,
  name: "Coffee Mug",
  price: 12,
  category: "Kitchen",
  tags: ["drinkware"],
  stock: 50
}
]);
//2.2
db.orders.insertMany([
{
  _id: 1,
  customer: "Alice",
  date: new Date("2024-03-01"),
  items: [
    { productId: 1, quantity: 2 },
    { productId: 5, quantity: 3 }
  ],
  total: 200,
  status: "completed"
},
{
  _id: 2,
  customer: "Bob",
  date: new Date("2024-03-10"),
  items: [
    { productId: 2, quantity: 1 }
  ],
  total: 120,
  status: "pending"
},
{
  _id: 3,
  customer: "Charlie",
  date: new Date("2024-02-15"),
  items: [
    { productId: 3, quantity: 1 }
  ],
  total: 900,
  status: "shipped"
},
{
  _id: 4,
  customer: "Alice",
  date: new Date("2024-03-20"),
  items: [
    { productId: 4, quantity: 1 }
  ],
  total: 150,
  status: "completed"
}
]);

// 3.1 FIND
// 1.	Find all products in the products collection.
db.products.find()

// 2.	Find all electronics (category: "Electronics") and display only the name and price(projection).
db.products.find(
    {category: "Electronics"},
    {name: 1, price: 1, _id: 0})

// 3.	Find products with price > 50 and sort them by price descending.
db.products.find({price: {$gt: 50}}).sort({price: -1})

// 3.2 INSERT
db.products.insertOne({
  _id: 6,
  name: "Bluetooth Speaker",
  price: 49.99,
  category: "Electronics",
  tags: ["speaker", "audio"],
  stock: 60
})

// 3.3 UPDATE
// 5.	Increase the price of all electronics products by 10% (use $mul operator).
db.products.updateMany(
    {category: "Electronics"},
    {$mul: {price: 1.1}})

// 6.	Add a new tag "best seller" to the product named "Smart Watch" (use $push to add to array).
db.products.updateOne(
    {name: "Smart Watch"},
    {$push: {tags: "best seller"}})

// 3.4 DELETE
// 7.	Delete the product with _id: 6 (the Bluetooth Speaker).
db.products.deleteOne({_id: 6})

// 8.	Delete all products with stock less than 10 (if any; you may insert a low stock product for practice).
db.products.deleteMany({stock: {$lt: 10}})

// PART 4: QUERY OPERATORS
// 1.	Find products whose price is between 20 and 100 (inclusive).
db.products.find({
    price: {$gte: 20, $lte: 100}
    })

// 2.	Find orders that have status either "pending" or "shipped".
db.orders.find({
    status: {$in: [ "pending", "shipped" ]}
    })

// 3.	Find products whose tags array contains the word "wireless".
db.products.find({
    tags: "wireless"
    })

// 4.	Find orders where the customer is not "Alice".
db.orders.find({
    customer: {$ne: "Alice"}
    })

// PART 5: AGGREGATION
// 1.	Total revenue from all orders (sum of the total field in orders).
db.orders.aggregate([
    {
        $group: {
             _id: null,
             totalRevenue: {$sum: "$total"}
             }
         }
    ])

// 2.	Average order value per customer.
db.orders.aggregate([
    {
        $group: {
             _id: "$customer",
             avgOrder: {$avg: "$total"}
             }
         }
    ])

// 3.	Top selling products:
// Unwind the items array in orders, group by productId, sum the quantities,
//  then join with products collection to get product names.
// (Hint: use $lookup to bring product details.)
db.orders.aggregate([
    {unwind: "$items"},
    {
        $group: {
            _id: "$items.productId",
            totalSold: {$sum: "$items.quantity"}
            }
        },
    {
        $lookup: {
            from: "products",
            localField: "_id",
            foreignField: "_id",
            as: "productInfo"
            }
        }
    ])

// 4.	Monthly order count – group orders by month and count how many orders were placed each month.
db.orders.aggregate([
    {
        $group: {
                _id: {$month: "$date"},
                count: {$sum: 1}
                }
        }
    ])