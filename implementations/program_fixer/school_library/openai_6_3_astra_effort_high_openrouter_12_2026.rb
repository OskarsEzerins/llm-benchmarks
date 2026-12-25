require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, 'Subclasses must implement correct_name'
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    super[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person

    @book.rentals << self
    @person.rentals << self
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
    return unless student.is_a?(Student)

    student.classroom = self
    student
  end

  def remove_student(student)
    return unless @students.include?(student)

    student.classroom = nil
    student
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :rentals, :parent_permission

  @@next_id = 0

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @@next_id += 1
    @id = @@next_id
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def name=(value)
    normalized_name = value.to_s.strip
    @name = normalized_name.empty? ? 'Unknown' : normalized_name
  end

  def age=(value)
    normalized_age = value.to_s.strip
    @age = normalized_age.match?(/\A\d+\z/) ? normalized_age.to_i : 0
  end

  def parent_permission=(value)
    @parent_permission = value == true ||
                         %w[y yes true].include?(value.to_s.strip.downcase)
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
    @age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    return unless room.nil? || room.is_a?(Classroom)

    @classroom.students.delete(self) if @classroom && @classroom != room

    @classroom = room

    if @classroom && !@classroom.students.include?(self)
      @classroom.students << self
    end

    @classroom
  end

  def assign_classroom(room)
    self.classroom = room
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(age, name, parent_permission: true)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

class App
  attr_reader :books, :people, :rentals

  def initialize
    @books = []
    @people = []
    @rentals = []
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
    choice = read_input('Student (1) or Teacher (2)? ')

    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection. Please enter 1 or 2.'
      nil
    end
  end

  def create_student
    name = read_input('Name: ')

    if name.nil? || name.empty?
      puts 'Invalid name. Name cannot be empty.'
      return
    end

    age = read_integer('Age: ')

    if age.nil?
      puts 'Invalid age. Please enter a non-negative integer.'
      return
    end

    permission = read_input('Parent permission? [Y/N]: ')&.upcase

    unless %w[Y N].include?(permission)
      puts 'Invalid parent permission. Please enter Y or N.'
      return
    end

    student = Student.new(age, nil, name, parent_permission: permission == 'Y')
    @people << student

    puts 'Student created successfully.'
    student
  end

  def create_teacher
    name = read_input('Name: ')

    if name.nil? || name.empty?
      puts 'Invalid name. Name cannot be empty.'
      return
    end

    age = read_integer('Age: ')

    if age.nil?
      puts 'Invalid age. Please enter a non-negative integer.'
      return
    end

    specialization = read_input('Specialization: ')

    if specialization.nil? || specialization.empty?
      puts 'Invalid specialization. Specialization cannot be empty.'
      return
    end

    teacher = Teacher.new(age, specialization, name)
    @people << teacher

    puts 'Teacher created successfully.'
    teacher
  end

  def create_book
    title = read_input('Title: ')

    if title.nil? || title.empty?
      puts 'Invalid title. Title cannot be empty.'
      return
    end

    author = read_input('Author: ')

    if author.nil? || author.empty?
      puts 'Invalid author. Author cannot be empty.'
      return
    end

    book = Book.new(title, author)
    @books << book

    puts 'Book created successfully.'
    book
  end

  def create_rental
    if @books.empty?
      puts 'No books available'
      return
    end

    if @people.empty?
      puts 'No one has registered'
      return
    end

    puts 'Select a book'

    @books.each_with_index do |book, index|
      puts "#{index}: #{book.title} by #{book.author}"
    end

    book_index = read_integer('Book index: ')

    unless valid_index?(book_index, @books)
      puts 'Invalid book index.'
      return
    end

    puts 'Select a person'

    @people.each_with_index do |person, index|
      puts "#{index}: [#{person.class}] #{person.name}, ID: #{person.id}"
    end

    person_index = read_integer('Person index: ')

    unless valid_indices?(person_index, book_index)
      puts 'Invalid person index.'
      return
    end

    date = read_input('Date (YYYY-MM-DD, blank for today): ')
    date = Date.today if date.nil? || date.empty?

    rental = Rental.new(date, @books[book_index], @people[person_index])
    @rentals << rental

    puts 'Rental created successfully.'
    rental
  end

  def list_rentals
    person_id = read_integer('ID of person: ')

    if person_id.nil?
      puts 'Invalid person ID.'
      return
    end

    person = @people.find { |individual| individual.id == person_id }

    unless person
      puts 'Person not found.'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found for this person.'
      return
    end

    puts "Rentals for #{person.name}:"

    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title} by #{rental.book.author}"
    end
  end

  private

  def read_input(prompt)
    print prompt
    gets&.strip
  end

  def read_integer(prompt)
    input = read_input(prompt)
    return nil unless input&.match?(/\A\d+\z/)

    input.to_i
  end

  def valid_index?(index, collection)
    index.is_a?(Integer) && index >= 0 && index < collection.length
  end

  def valid_indices?(person_index, book_index)
    valid_index?(person_index, @people) &&
      valid_index?(book_index, @books)
  end
end