class App
  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each { |book| puts "title: #{book.title}, author: #{book.author}" }
  end

  def list_people
    puts 'No one has registered' if @people.empty?
    @people.each do |person|
      puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    case read_input('Student(3) or Teacher(1)? ')
    when '3'
      create_student
    when '1'
      create_teacher
    else
      puts 'Invalid selection'
    end
  end

  def create_student
    name = read_input('Name: ')
    age = read_age
    return if age.nil?

    permission = read_input('Parent permission? [Y/N] ')&.upcase
    unless %w[Y N].include?(permission)
      puts 'Invalid parent permission; enter Y or N'
      return
    end

    student = Student.new(age, nil, name, parent_permission: permission == 'Y')
    @people << student
    student
  end

  def create_teacher
    name = read_input('Name: ')
    age = read_age
    return if age.nil?

    specialization = read_input('Specialization: ')
    return if specialization.nil?

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    title = read_input('Title: ')
    author = read_input('Author: ')
    return if title.nil? || author.nil?

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'At least one book and one person are required'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |book, index| puts "#{index}: #{book.title}" }
    book_index = parse_integer(gets&.strip)
    unless valid_index?(book_index, @books)
      puts 'Invalid book selection'
      return
    end

    puts 'Select person'
    @people.each_with_index { |person, index| puts "#{index}: #{person.name}" }
    person_index = parse_integer(gets&.strip)
    unless valid_indices?(person_index, book_index)
      puts 'Invalid person selection'
      return
    end

    date = read_input('Date: ')
    if date.nil? || date.empty?
      puts 'A rental date is required'
      return
    end

    Rental.new(date, @books[book_index], @people[person_index])
  end

  def list_rentals
    id = parse_integer(read_input('ID of person: '))
    person = @people.find { |entry| entry.id == id }

    if person.nil? || person.rentals.empty?
      puts 'No rentals found'
      return
    end

    person.rentals.each { |rental| puts "#{rental.date} - #{rental.book.title}" }
  end

  private

  def read_input(prompt)
    print prompt
    gets&.strip
  end

  def parse_integer(value)
    Integer(value, 10, exception: false)
  end

  def read_age
    age = parse_integer(read_input('Age: '))
    return age if age && age >= 0

    puts 'Age must be a non-negative integer'
    nil
  end

  def valid_index?(index, collection)
    index.is_a?(Integer) && index >= 0 && index < collection.length
  end

  def valid_indices?(person_index, book_index)
    valid_index?(person_index, @people) && valid_index?(book_index, @books)
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement correct_name"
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
    student.classroom = self
    student
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :parent_permission, :rentals

  @next_id = 0

  def self.next_id
    @next_id += 1
  end

  def initialize(age, name = 'Unknown', parent_permission: true)
    @id = Person.next_id
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def name=(value)
    text = value.to_s
    @name = text.strip.empty? ? 'Unknown' : text
  end

  def age=(value)
    age = case value
          when Integer then value
          when String then Integer(value, 10, exception: false)
          end
    @age = age && age >= 0 ? age : 0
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

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom&.students&.delete(self) unless @classroom.equal?(room)
    @classroom = room
    room.students << self if room && !room.students.include?(self)
  end

  def assign_classroom(room)
    self.classroom = room
  end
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