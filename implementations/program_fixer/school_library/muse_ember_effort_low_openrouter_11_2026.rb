require 'date'

class App
  attr_accessor :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each do |bk|
      puts "Title: #{bk.title}, Author: #{bk.author}"
    end
  end

  def list_people
    puts 'No one has registered' unless @people.any?
    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Do you want to create a student (1) or a teacher (2)? [1/2] '
    choice = gets&.chomp&.strip
    if choice == '1' || choice&.downcase == 'student'
      create_student
    elsif choice == '2' || choice&.downcase == 'teacher'
      create_teacher
    else
      puts 'Invalid input'
    end
  end

  def create_student
    print 'Name: '
    nm = gets&.chomp
    nm = 'Unknown' if nm.nil? || nm.strip.empty?
    print 'Age: '
    ag_input = gets&.chomp
    ag = ag_input.nil? ? 0 : ag_input.to_i
    print 'Parent permission? [Y/N] '
    perm_input = gets&.chomp
    parent_permission = !perm_input.nil? && %w[y Y].include?(perm_input.strip)
    stu = Student.new(ag, nil, nm, parent_permission: parent_permission)
    @people << stu
  end

  def create_teacher
    print 'Name: '
    nm = gets&.chomp
    nm = 'Unknown' if nm.nil? || nm.strip.empty?
    print 'Age: '
    ag_input = gets&.chomp
    ag = ag_input.nil? ? 0 : ag_input.to_i
    print 'Specialization: '
    spec = gets&.chomp
    spec = '' if spec.nil?
    t = Teacher.new(ag, spec, nm)
    @people << t
  end

  def create_book
    print 'Title: '
    t = gets&.chomp
    t = '' if t.nil?
    print 'Author: '
    a = gets&.chomp
    a = '' if a.nil?
    @books << Book.new(t, a)
  end

  def create_rental
    puts 'Select a book from the following list by number (not id)'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi_input = gets
    bi = bi_input.nil? ? -1 : bi_input.to_i
    puts 'Select a person from the following list by number (not id)'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi_input = gets
    pi = pi_input.nil? ? -1 : pi_input.to_i
    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return
    end
    Rental.new(Date.today, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets&.chomp
    pid = pid_input.nil? ? nil : pid_input.to_i
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(p_i, b_i)
    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, 'Nameable is an abstract class'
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
    name = super.to_s
    name.length > 10 ? name[0, 10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self if book && book.rentals
    person.rentals << self if person && person.rentals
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

  def add_student(stud)
    @students << stud unless @students.include?(stud)
    stud.classroom = self
  end
end

class Person < Nameable
  attr_accessor :name, :age, :rentals, :id
  attr_reader :parent_permission

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @id = rand(1000) + 1
    @name = name.nil? || (name.respond_to?(:empty?) && name.empty?) ? 'Unknown' : name
    @age = age.nil? ? 0 : age.to_i
    @parent_permission = parent_permission ? true : false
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

  def initialize(age, classroom, name, parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = classroom
    if classroom && classroom.students && !classroom.students.include?(self)
      classroom.students << self
    end
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    if room && room.students && !room.students.include?(self)
      room.students << self
    end
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(*args)
    age = nil
    specialization = nil
    name = nil
    if args.length == 3
      if args[0].is_a?(Integer) || (args[0].is_a?(String) && args[0].match?(/\A-?\d+\z/))
        age, specialization, name = args
      elsif args[2].is_a?(Integer) || (args[2].is_a?(String) && args[2].match?(/\A-?\d+\z/))
        name, specialization, age = args
      else
        age, specialization, name = args
      end
    elsif args.length == 2
      name, specialization = args
      age = 0
    elsif args.length == 1
      name = args[0]
      age = 0
      specialization = nil
    else
      name = 'Unknown'
      age = 0
      specialization = nil
    end
    super(name, age.nil? ? 0 : age.to_i)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end