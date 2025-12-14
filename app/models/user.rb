class User < ApplicationRecord
  has_secure_token :api_key

  has_many :tasks, dependent: :destroy

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true
end
