using Caspian.Common.Attributes;
using System.ComponentModel.DataAnnotations;

namespace Institute.Model
{
    /// <summary>Values start at 1, so Caspian treats 0 as "not specified" and asks for a value on save.</summary>
    public enum Gender : byte
    {
        [Display(Name = "Male")]
        Male = 1,

        [Display(Name = "Female")]
        Female
    }

    public enum AcademicRank : byte
    {
        [Display(Name = "Lecturer")]
        Lecturer = 1,

        [Display(Name = "Assistant professor")]
        AssistantProfessor,

        [Display(Name = "Associate professor")]
        AssociateProfessor,

        [Display(Name = "Professor")]
        Professor
    }

    /// <summary>A student's year of study.</summary>
    public enum StudentLevel : byte
    {
        [Display(Name = "Freshman")]
        Freshman = 1,

        [Display(Name = "Sophomore")]
        Sophomore,

        [Display(Name = "Junior")]
        Junior,

        [Display(Name = "Senior")]
        Senior
    }

    /// <summary>Extracurricular activities. A bitwise enum: a student can have several, and none is allowed.</summary>
    [EnumType(IsBitwise = true)]
    public enum StudentActivity : byte
    {
        [Display(Name = "Sports")]
        Sports = 1,

        [Display(Name = "Music")]
        Music = 2,

        [Display(Name = "Art")]
        Art = 4,

        [Display(Name = "Science club")]
        ScienceClub = 8,

        [Display(Name = "Volunteering")]
        Volunteering = 16
    }

    public enum WeekDay : byte
    {
        [Display(Name = "Monday")]
        Monday = 1,

        [Display(Name = "Tuesday")]
        Tuesday,

        [Display(Name = "Wednesday")]
        Wednesday,

        [Display(Name = "Thursday")]
        Thursday,

        [Display(Name = "Friday")]
        Friday,

        [Display(Name = "Saturday")]
        Saturday,

        [Display(Name = "Sunday")]
        Sunday
    }
}
