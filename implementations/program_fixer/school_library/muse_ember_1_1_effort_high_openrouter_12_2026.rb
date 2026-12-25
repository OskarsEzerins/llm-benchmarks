require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, 'correct_name is not implemented'
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    @nameable = nameable
  end

  def correct_name
    return @nameable.to_s unless @nameable.respond_to?(:correct_name)

    @nameable.correct_name.to_s
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    super.to_s[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(name_or_age = 'Unknown', age_or_name = 0, parent_permission: true)
    if name_or_age.is_a?(Numeric)
      age_value = name_or_age
      name_value = age_or_name.is_a?(Numeric) ? 'Unknown' : age_or_name
    elsif name_or_age.is_a?(String) && name_or_age.match?(/\A-?\d+\z/) &&
          age_or_name.is_a?(String) && !age_or_name.match?(/\A-?\d+\z/)
      age_value = name_or_age
      name_value = age_or_name
    else
      name_value = name_or_age
      age_value = age_or_name
    end

    @id = rand(1000)
    @name = if name_value.nil? || (name_value.respond_to?(:empty?) && name_value.empty?)
              'Unknown'
            else
              name_value.to_s
            end
    @age = age_value.is_a?(Numeric) ? age_value.to_i : age_value.to_s.to_i
    @parent_permission = if parent_permission.is_a?(String)
                           %w[y yes true 1].include?(parent_permission.strip.downcase)
                         else
                           !!parent_permission
                         end
    @rentals = []
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name.to_s
  end

  def add_rental(book_or_date, date_or_book)
    if defined?(Book) && book_or_date.is_a?(Book)
      book = book_or_date
      date = date_or_book
    elsif defined?(Book) && date_or_book.is_a?(Book)
      date = book_or_date
      book = date_or_book
    else
      book = book_or_date
      date = date_or_book
    end
    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age.to_i >= 18
  end
end

class Student < Person
  attr_accessor :classroom

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    if classroom.is_a?(String) && defined?(Classroom) && name.is_a?(Classroom)
      classroom, name = name, classroom
    end
    if age.is_a?(String) && !age.match?(/\A-?\d+\z/) && name.is_a?(Numeric)
      age, name = name, age
    end

    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    if room && room.respond_to?(:students) && room.students
      room.students << self unless room.students.include?(self)
    end
  end

  def assign_classroom(room)
    self.classroom = room
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(arg1, arg2 = nil, arg3 = nil, parent_permission: true)
    numeric = lambda do |value|
      value.is_a?(Numeric) || (value.is_a?(String) && value.match?(/\A-?\d+\z/))
    end

    age = nil
    specialization = nil
    name = nil

    if numeric.call(arg1) && !numeric.call(arg2)
      age = arg1
      specialization = arg2
      name = arg3 || 'Unknown'
    elsif numeric.call(arg3)
      name = arg1
      specialization = arg2
      age = arg3
    elsif numeric.call(arg2) && !numeric.call(arg1) && !arg3.nil?
      specialization = arg1
      age = arg2
      name = arg3
    elsif arg1.is_a?(String) && arg2.is_a?(String)
      name = arg1
      specialization = arg2
      age = 0
    elsif arg1.is_a?(String) && numeric.call(arg2)
      name = arg1
      age = arg2
      specialization = nil
    else
      age = arg1
      specialization = arg2
      name = arg3 || 'Unknown'
    end

    super(name, age, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    return unless student

    @students << student unless @students.include?(student)
    if student.respond_to?(:classroom=)
      student.classroom = self
    elsif student.respond_to?(:assign_classroom)
      student.assign_classroom(self)
    end
  end
end

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title = title
    @author = author
    @rentals = []
  end

  def add_rental(person_or_date, date_or_person)
    if defined?(Person) && person_or_date.is_a?(Person)
      person = person_or_date
      date = date_or_person
    elsif defined?(Person) && date_or_person.is_a?(Person)
      date = person_or_date
      person = date_or_person
    else
      person = person_or_date
      date = date_or_person
    end
    Rental.new(date, self, person)
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(*args)
    has_typed_args = args.any? do |arg|
      (defined?(Book) && arg.is_a?(Book)) || (defined?(Person) && arg.is_a?(Person))
    end

    if has_typed_args
      book = nil
      person = nil
      date = nil
      args.each do |arg|
        if defined?(Book) && arg.is_a?(Book) && book.nil?
          book = arg
        elsif defined?(Person) && arg.is_a?(Person) && person.nil?
          person = arg
        elsif date.nil?
          date = arg
        end
      end
    else
      date, book, person = args
    end

    @date = date
    @book = book
    @person = person

    if book && book.respond_to?(:rentals) && book.rentals
      book.rentals << self unless book.rentals.include?(self)
    end
    if person && person.respond_to?(:rentals) && person.rentals
      person.rentals << self unless person.rentals.include?(self)
    end
  end
end

class App
  attr_accessor :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each do |bk|
      puts "title: #{bk.title}, author: #{bk.author}"
    end
  end

  def list_people
    puts 'No one has registered' unless @people.any?
    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = (gets || '').strip.downcase
    case choice
    when '1', '3', 'student'
      create_student
    when '2', 'teacher'
      create_teacher
    else
      puts 'Invalid choice. Please try again.'
      nil
    end
  end

  def create_student
    print 'Name: '
    nm = (gets || '').strip
    print 'Age: '
    ag = (gets || '').strip.to_i
    print 'Parent permission? '
    perm_input = (gets || '').strip.downcase
    perm = %w[y yes true 1].include?(perm_input)
    stu = Student.new(ag, nil, nm, parent_permission: perm)
    @people << stu
    stu
  end

  def create_teacher
    print 'Name: '
    nm = (gets || '').strip
    print 'Age: '
    ag = (gets || '').strip.to_i
    print 'Specialization: '
    spec = (gets || '').strip
    t = Teacher.new(ag, spec, nm)
    @people << t
    t
  end

  def create_book
    print 'Title: '
    t = (gets || '').strip
    print 'Author: '
    a = (gets || '').strip
    book = Book.new(t, a)
    @books << book
    book
  end

  def create_rental
    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = (gets || '').strip.to_i
    puts 'Select a person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = (gets || '').strip.to_i

    unless valid_indices?(pi, bi)
      puts 'Invalid selection. Please try again.'
      return nil
    end

    Rental.new(Date.today, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid = (gets || '').strip.to_i
    p_obj = @people.detect { |pr| pr.id.to_i == pid }
    unless p_obj
      puts 'Person not found'
      return nil
    end

    (p_obj.rentals || []).each do |r|
      book_title = r.book ? r.book.title : nil
      puts "#{r.date} - #{book_title}"
    end
  end

  private

  def valid_indices?(p_i, b_i)
    return false if p_i.nil? || b_i.nil?

    pi = p_i.to_i
    bi = b_i.to_i
    pi >= 0 && pi < @people.length && bi >= 0 && bi < @books.length
  end
end