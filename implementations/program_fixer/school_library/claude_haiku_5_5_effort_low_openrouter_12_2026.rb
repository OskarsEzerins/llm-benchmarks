require 'date'

class App
  def initialize
    @books  = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each do |bk|
      puts "title: #{bk.title}, author: #{bk.author}"
    end
  end

  def list_people
    puts 'No one has registered' if @people.empty?
    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = gets.to_s.strip
    case choice
    when '1' then create_student
    when '2' then create_teacher
    else
      puts 'Invalid selection'
    end
  end

  def create_student
    print 'Name: '
    nm = gets.to_s.strip
    if nm.empty?
      puts 'Invalid name'
      return
    end

    print 'Age: '
    ag = parse_age(gets)
    if ag.nil?
      puts 'Invalid age'
      return
    end

    print 'Parent permission? (Y/N) '
    answer = gets.to_s.strip.upcase
    unless %w[Y N].include?(answer)
      puts 'Invalid parent permission response'
      return
    end

    stu = Student.new(ag, nil, nm, parent_permission: answer == 'Y')
    @people << stu
    stu
  end

  def create_teacher
    print 'Name: '
    nm = gets.to_s.strip
    if nm.empty?
      puts 'Invalid name'
      return
    end

    print 'Age: '
    ag = parse_age(gets)
    if ag.nil?
      puts 'Invalid age'
      return
    end

    print 'Specialization: '
    spec = gets.to_s.strip
    spec = nil if spec.empty?

    t = Teacher.new(ag, spec, nm)
    @people << t
    t
  end

  def create_book
    print 'Title: '
    t = gets.to_s.strip
    print 'Author: '
    a = gets.to_s.strip
    book = Book.new(t, a)
    @books << book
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
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = parse_index(gets)
    unless valid_index?(bi, @books)
      puts 'Invalid book selection'
      return
    end

    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_index(gets)
    unless valid_index?(pi, @people)
      puts 'Invalid person selection'
      return
    end

    Rental.new(Date.today.to_s, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid = parse_index(gets)
    p_obj = pid && @people.find { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def parse_age(input)
    value = Integer(input.to_s.strip, 10)
    value.negative? ? nil : value
  rescue ArgumentError, TypeError
    nil
  end

  def parse_index(input)
    Integer(input.to_s.strip, 10)
  rescue ArgumentError, TypeError
    nil
  end

  def valid_index?(index, collection)
    !index.nil? && index >= 0 && index < collection.length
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
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date   = date
    @book   = book
    @person = person
    book.rentals << self
    person.rentals << self
  end
end

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title    = title
    @author   = author
    @rentals  = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label    = label
    @students = []
  end

  def add_student(stud)
    stud.classroom = self
    @students << stud unless @students.include?(stud)
    stud
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals
  attr_reader :parent_permission

  @@next_id = 0

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @@next_id += 1
    @id = @@next_id
    @name = (name.nil? || name.to_s.strip.empty?) ? 'Unknown' : name.to_s
    @age = age.is_a?(Integer) && age >= 0 ? age : 0
    @parent_permission = parent_permission == true
    @rentals = []
  end

  def parent_permission?
    @parent_permission
  end

  def can_use_services?
    of_age? || parent_permission?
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

  def initialize(age, classroom, name, parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    return if room.nil?
    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name)
    super(age, name)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end