require 'date'

class App
  attr_accessor :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |bk|
      puts "Title: #{bk.title}, Author: #{bk.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |human|
      puts "[#{human.class}] ID: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Do you want to create a student (1) or a teacher (2)? [Input the number]: '
    choice = gets&.chomp
    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid option. Please enter 1 for Student or 2 for Teacher.'
    end
  end

  def create_student
    print 'Name: '
    name = gets&.chomp.to_s.strip
    name = 'Unknown' if name.empty?

    print 'Age: '
    age = parse_age(gets&.chomp)
    if age.nil?
      puts 'Invalid age. Please enter a non-negative integer.'
      return
    end

    print 'Has parent permission? [Y/N]: '
    perm = gets&.chomp&.upcase
    unless %w[Y N].include?(perm)
      puts 'Invalid input for parent permission. Please enter Y or N.'
      return
    end

    student = Student.new(age, nil, name, parent_permission: perm == 'Y')
    @people << student
    puts 'Student created successfully'
  end

  def create_teacher
    print 'Name: '
    name = gets&.chomp.to_s.strip
    name = 'Unknown' if name.empty?

    print 'Age: '
    age = parse_age(gets&.chomp)
    if age.nil?
      puts 'Invalid age. Please enter a non-negative integer.'
      return
    end

    print 'Specialization: '
    specialization = gets&.chomp.to_s.strip
    specialization = 'General' if specialization.empty?

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    puts 'Teacher created successfully'
  end

  def create_book
    print 'Title: '
    title = gets&.chomp.to_s.strip
    print 'Author: '
    author = gets&.chomp.to_s.strip

    if title.empty? || author.empty?
      puts 'Title and author cannot be empty.'
      return
    end

    @books << Book.new(title, author)
    puts 'Book created successfully'
  end

  def create_rental
    if @books.empty?
      puts 'No books available to rent.'
      return
    end

    if @people.empty?
      puts 'No people registered to rent books.'
      return
    end

    puts 'Select a book from the following list by number'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title} by #{b.author}" }
    book_index = parse_index(gets&.chomp)

    puts 'Select a person from the following list by number'
    @people.each_with_index { |p, i| puts "#{i}: [#{p.class}] #{p.name} (ID: #{p.id})" }
    person_index = parse_index(gets&.chomp)

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection. Please select valid indices.'
      return
    end

    print 'Date (YYYY-MM-DD): '
    date = gets&.chomp.to_s.strip
    date = Date.today.to_s if date.empty?

    Rental.new(date, @books[book_index], @people[person_index])
    puts 'Rental created successfully'
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets&.chomp
    if pid_input.nil? || !pid_input.strip.match?(/\A\d+\z/)
      puts 'Invalid ID.'
      return
    end

    pid = pid_input.strip.to_i
    person = @people.find { |pr| pr.id == pid }
    if person.nil?
      puts 'Person not found.'
      return
    end

    person.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(person_index, book_index)
    return false if person_index.nil? || book_index.nil?

    person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.length
  end

  def parse_age(input)
    return nil if input.nil? || !input.strip.match?(/\A\d+\z/)

    input.strip.to_i
  end

  def parse_index(input)
    return nil if input.nil? || !input.strip.match?(/\A\d+\z/)

    input.strip.to_i
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
  end
end

class Decorator < Nameable
  attr_accessor :nameable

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
    name = super
    return '' if name.nil?

    name.length > 10 ? name[0...10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super
    return '' if name.nil?

    name.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    @book.rentals << self if @book&.rentals
    @person.rentals << self if @person&.rentals
  end
end

class Book
  attr_accessor :title, :author, :rentals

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
  attr_accessor :label, :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    @students << student unless @students.include?(student)
    student.classroom = self
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(age, name = 'Unknown', parent_permission: true)
    super()
    @id = rand(1..1000)
    @name = name.nil? || name.to_s.strip.empty? ? 'Unknown' : name.to_s.strip
    @age = [age.to_i, 0].max
    @parent_permission = !!parent_permission
    @rentals = []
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

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    room.students << self unless room.nil? || room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: true)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end