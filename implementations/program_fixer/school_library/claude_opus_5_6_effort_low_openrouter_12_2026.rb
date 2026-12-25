require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement correct_name"
  end
end

class Decorator < Nameable
  def initialize(nameable)
    super()
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  MAX_LENGTH = 10

  def correct_name
    super.to_s[0, MAX_LENGTH]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Rental
  attr_accessor :date
  attr_reader :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self
    person.rentals << self
  end
end

class Book
  attr_accessor :title, :author
  attr_reader :rentals

  def initialize(title, author)
    @title = title
    @author = author
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    student.classroom = self
  end
end

class Person < Nameable
  DEFAULT_NAME = 'Unknown'.freeze
  ADULT_AGE = 18

  attr_accessor :id
  attr_reader :name, :age, :rentals, :parent_permission

  @last_id = 0

  # The counter lives on Person so that IDs are unique across all subclasses.
  def self.next_id
    Person.instance_eval { @last_id += 1 }
  end

  # Returns a non-negative Integer, or nil when the value is not a valid age.
  def self.parse_age(value)
    text = value.to_s.strip
    text.match?(/\A\d+\z/) ? text.to_i : nil
  end

  def initialize(name = DEFAULT_NAME, age = 0, parent_permission: true)
    super()
    @id = Person.next_id
    self.name = name
    self.age = age
    @parent_permission = parent_permission == true
    @rentals = []
  end

  def name=(value)
    text = value.to_s
    @name = text.strip.empty? ? DEFAULT_NAME : text
  end

  def age=(value)
    @age = Person.parse_age(value) || 0
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age >= ADULT_AGE
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = DEFAULT_NAME, parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '¯\(ツ)/¯'
  end

  def classroom=(room)
    @classroom.students.delete(self) if @classroom && !@classroom.equal?(room)
    @classroom = room
    return if room.nil?

    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization = nil, name = DEFAULT_NAME)
    super(name, age)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

class App
  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |book|
      puts "Title: #{book.title}, Author: #{book.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |person|
      puts "[#{person.class}] ID: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    choice = prompt('Student (1) or Teacher (2)? ')

    case choice
    when '1' then create_student
    when '2' then create_teacher
    else puts 'Invalid selection. Please choose 1 or 2.'
    end
  end

  def create_student
    name = prompt('Name: ')
    age = prompt_age
    return if age.nil?

    permission = prompt_permission
    return if permission.nil?

    @people << Student.new(age, nil, name, parent_permission: permission)
    puts 'Student created successfully'
  end

  def create_teacher
    name = prompt('Name: ')
    age = prompt_age
    return if age.nil?

    specialization = prompt('Specialization: ')
    @people << Teacher.new(age, specialization, name)
    puts 'Teacher created successfully'
  end

  def create_book
    title = prompt('Title: ')
    author = prompt('Author: ')
    @books << Book.new(title, author)
    puts 'Book created successfully'
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'At least one book and one person are required to create a rental'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |book, i| puts "#{i}: #{book.title}" }
    book_index = read_index

    puts 'Select person'
    @people.each_with_index { |person, i| puts "#{i}: #{person.name}" }
    person_index = read_index

    unless valid_indices?(person_index, book_index)
      puts 'Invalid book or person selection'
      return
    end

    Rental.new(Date.today, @books[book_index], @people[person_index])
    puts 'Rental created successfully'
  end

  def list_rentals
    person_id = prompt('ID of person: ').to_i
    person = @people.detect { |candidate| candidate.id == person_id }

    if person.nil?
      puts 'Person not found'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found for this person'
      return
    end

    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title} by #{rental.book.author}"
    end
  end

  private

  def prompt(message)
    print message
    read_line
  end

  def read_line
    gets.to_s.strip
  end

  def read_index
    input = read_line
    input.match?(/\A\d+\z/) ? input.to_i : nil
  end

  def prompt_age
    age = Person.parse_age(prompt('Age: '))
    puts 'Invalid age. Please enter a non-negative whole number.' if age.nil?
    age
  end

  def prompt_permission
    case prompt('Parent permission? [Y/N] ').upcase
    when 'Y' then true
    when 'N' then false
    else
      puts 'Invalid response. Please enter Y or N.'
      nil
    end
  end

  def valid_indices?(person_index, book_index)
    return false if person_index.nil? || book_index.nil?

    person_index.between?(0, @people.length - 1) &&
      book_index.between?(0, @books.length - 1)
  end
end