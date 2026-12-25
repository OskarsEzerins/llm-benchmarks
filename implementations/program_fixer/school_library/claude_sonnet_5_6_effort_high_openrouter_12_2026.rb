require 'date'

class App
  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    return puts 'No books available' if @books.empty?

    @books.each do |book|
      puts "title: #{book.title}, author: #{book.author}"
    end
  end

  def list_people
    return puts 'No one has registered' if @people.empty?

    @people.each do |person|
      puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    case prompt('Student(1) or Teacher(2)? ')
    when '1' then create_student
    when '2' then create_teacher
    else puts 'Invalid selection'
    end
  end

  def create_student
    name = prompt('Name: ')
    age = prompt('Age: ')
    permission = prompt('Parent permission? [Y/N] ').upcase == 'Y'
    student = Student.new(age, nil, name, parent_permission: permission)
    @people << student
    student
  end

  def create_teacher
    name = prompt('Name: ')
    age = prompt('Age: ')
    specialization = prompt('Specialization: ')
    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    title = prompt('Title: ')
    author = prompt('Author: ')
    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    return puts 'No books available' if @books.empty?
    return puts 'No one has registered' if @people.empty?

    puts 'Select a book'
    @books.each_with_index { |book, i| puts "#{i}: #{book.title}" }
    book_index = parse_integer(prompt(''))

    puts 'Select person'
    @people.each_with_index { |person, i| puts "#{i}: #{person.name}" }
    person_index = parse_integer(prompt(''))

    return puts 'Invalid selection' unless valid_indices?(person_index, book_index)

    Rental.new(Date.today, @books[book_index], @people[person_index])
  end

  def list_rentals
    person_id = parse_integer(prompt('ID of person: '))
    person = @people.find { |candidate| candidate.id == person_id }

    return puts 'Person not found' unless person
    return puts 'No rentals found' if person.rentals.empty?

    person.rentals.each { |rental| puts "#{rental.date} - #{rental.book.title}" }
  end

  private

  def prompt(message)
    print message
    gets.to_s.strip
  end

  def parse_integer(value)
    Integer(value, 10, exception: false)
  end

  def valid_indices?(person_index, book_index)
    return false if person_index.nil? || book_index.nil?

    person_index.between?(0, @people.length - 1) && book_index.between?(0, @books.length - 1)
  end
end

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
    student.classroom = self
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

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    super()
    @id = Person.next_id
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def name=(value)
    @name = value.to_s.strip.empty? ? 'Unknown' : value.to_s
  end

  def age=(value)
    number = value.is_a?(Integer) ? value : Integer(value.to_s.strip, 10, exception: false)
    @age = number && number >= 0 ? number : 0
  end

  def parent_permission=(value)
    @parent_permission = value == true || value.to_s.strip.upcase == 'Y'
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
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    return if @classroom == room

    @classroom&.students&.delete(self)
    @classroom = room
    room&.add_student(self)
  end

  alias assign_classroom classroom=
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(name, age)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end