require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement #correct_name"
  end
end

class Decorator < Nameable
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

class Person < Nameable
  @next_id = 0

  def self.next_id
    @next_id += 1
  end

  def self.parse_age(value)
    age = case value
          when Integer then value
          when String then Integer(value.strip, 10, exception: false)
          end
    age if age && age >= 0
  end

  attr_reader :id, :name, :age, :parent_permission, :rentals

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @id = Person.next_id
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def name=(value)
    text = value.to_s.strip
    @name = text.empty? ? 'Unknown' : text
  end

  def age=(value)
    @age = Person.parse_age(value) || 0
  end

  def parent_permission=(value)
    @parent_permission = value.equal?(true)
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
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom.students.delete(self) if @classroom && !@classroom.equal?(room)
    @classroom = room
    room.students << self if room && !room.students.include?(self)
  end

  alias_method :assign_classroom, :classroom=
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(age, name)
    @specialization = specialization
  end

  def can_use_services?
    true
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

class App
  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each do |book|
      puts "Title: #{book.title}, Author: #{book.author}"
    end
  end

  def list_people
    puts 'No one has registered' if @people.empty?
    @people.each do |person|
      puts "[#{person.class}] ID: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    case read_input('Student (1) or Teacher (2)? ')
    when '1' then create_student
    when '2' then create_teacher
    else puts 'Invalid selection'
    end
  end

  def create_student
    name = read_input('Name: ')
    age = Person.parse_age(read_input('Age: '))
    return puts 'Invalid age' if age.nil?

    permission = read_input('Parent permission? (Y/N): ')&.upcase
    return puts 'Invalid parent permission response' unless %w[Y N].include?(permission)

    student = Student.new(age, nil, name, parent_permission: permission == 'Y')
    @people << student
    student
  end

  def create_teacher
    name = read_input('Name: ')
    age = Person.parse_age(read_input('Age: '))
    return puts 'Invalid age' if age.nil?

    specialization = read_input('Specialization: ')
    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    title = read_input('Title: ')
    author = read_input('Author: ')
    return puts 'A title and author are required' if title.to_s.empty? || author.to_s.empty?

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    return puts 'No books available' if @books.empty?
    return puts 'No one has registered' if @people.empty?

    puts 'Select a book'
    @books.each_with_index { |book, index| puts "#{index}: #{book.title}" }
    book_index = read_integer

    puts 'Select a person'
    @people.each_with_index { |person, index| puts "#{index}: #{person.name}" }
    person_index = read_integer

    return puts 'Invalid book or person selection' unless valid_indices?(person_index, book_index)

    person = @people[person_index]
    return puts 'This person does not have permission to use library services' unless person.can_use_services?

    Rental.new(Date.today, @books[book_index], person)
  end

  def list_rentals
    person_id = read_integer('ID of person: ')
    person = @people.find { |entry| entry.id == person_id }
    return puts 'Person not found' unless person
    return puts 'No rentals found' if person.rentals.empty?

    person.rentals.each { |rental| puts "#{rental.date} - #{rental.book.title}" }
  end

  private

  def read_input(prompt = nil)
    print prompt if prompt
    gets&.strip
  end

  def read_integer(prompt = nil)
    input = read_input(prompt)
    Integer(input, 10, exception: false) if input
  end

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) &&
      book_index.is_a?(Integer) &&
      person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.length
  end
end