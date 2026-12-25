require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement correct_name"
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    super()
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
  attr_accessor :date, :book, :person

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
    students << student unless students.include?(student)
    student.classroom = self unless student.classroom == self
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :parent_permission, :rentals

  @last_id = 0

  class << self
    def next_id
      @last_id += 1
    end
  end

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    @id = Person.next_id
    self.age = age
    self.name = name
    self.parent_permission = parent_permission
    @rentals = []
  end

  def name=(value)
    @name = value.to_s.strip.empty? ? 'Unknown' : value.to_s.strip
  end

  def age=(value)
    parsed = value.is_a?(Integer) ? value : Integer(value.to_s.strip, 10, exception: false)
    @age = parsed && parsed >= 0 ? parsed : 0
  end

  def parent_permission=(value)
    @parent_permission = [true, 'Y', 'y', 'true'].include?(value)
  end

  def can_use_services?
    of_age? || parent_permission
  end

  def correct_name
    name
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '¯\(ツ)/¯'
  end

  def classroom=(room)
    return if @classroom == room

    @classroom&.students&.delete(self)
    @classroom = room
    room&.add_student(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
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
    return puts('No books available') if @books.empty?

    @books.each do |book|
      puts "title: #{book.title}, author: #{book.author}"
    end
  end

  def list_people
    return puts('No one has registered') if @people.empty?

    @people.each do |person|
      puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    case read_input
    when '1' then create_student
    when '2' then create_teacher
    else puts 'Invalid selection'
    end
  end

  def create_student
    print 'Name: '
    name = read_input
    print 'Age: '
    age = read_integer
    return puts('Invalid age') unless age

    print 'Parent permission? [Y/N] '
    answer = read_input.upcase
    puts 'Invalid response, permission set to N' unless %w[Y N].include?(answer)
    @people << Student.new(age, nil, name, parent_permission: answer == 'Y')
    puts 'Student created successfully'
  end

  def create_teacher
    print 'Name: '
    name = read_input
    print 'Age: '
    age = read_integer
    return puts('Invalid age') unless age

    print 'Specialization: '
    specialization = read_input
    @people << Teacher.new(age, specialization, name)
    puts 'Teacher created successfully'
  end

  def create_book
    print 'Title: '
    title = read_input
    print 'Author: '
    author = read_input
    @books << Book.new(title, author)
    puts 'Book created successfully'
  end

  def create_rental
    return puts('No books available') if @books.empty?
    return puts('No one has registered') if @people.empty?

    puts 'Select a book'
    @books.each_with_index { |book, i| puts "#{i}: #{book.title}" }
    book_index = read_integer

    puts 'Select person'
    @people.each_with_index { |person, i| puts "#{i}: #{person.name}" }
    person_index = read_integer

    return puts('Invalid selection') unless valid_indices?(person_index, book_index)

    Rental.new(Date.today.to_s, @books[book_index], @people[person_index])
    puts 'Rental created successfully'
  end

  def list_rentals
    print 'ID of person: '
    id = read_integer
    person = @people.find { |p| p.id == id }
    return puts('Person not found') unless person
    return puts('No rentals found') if person.rentals.empty?

    person.rentals.each { |rental| puts "#{rental.date} - #{rental.book.title}" }
  end

  private

  def read_input
    gets.to_s.strip
  end

  def read_integer
    value = Integer(read_input, 10, exception: false)
    value if value && value >= 0
  end

  def valid_indices?(person_index, book_index)
    !person_index.nil? && !book_index.nil? &&
      person_index.between?(0, @people.length - 1) &&
      book_index.between?(0, @books.length - 1)
  end
end