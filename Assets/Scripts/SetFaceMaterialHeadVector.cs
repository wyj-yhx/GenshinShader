/******************************************************************************
 * 
 *  Description:
 *      1.设置面部材质的方向向量
 *
 *  Author:  WangYanJiang   （二十廿口北心水工）
 *       
 *  Date:  2025
 * 
 ******************************************************************************/

using UnityEngine;
    
[ExecuteInEditMode]     // 在编辑器中执行
public class SetFaceMaterialHeadVector : MonoBehaviour
{
    public Transform Head;  //头部的骨骼
    public Transform HeadForward;   // 前方
    public Transform HeadRight;     // 右方
    public Material FaceMaterial; 

    // Update is called once per frame
    void Update()
    {
        // 归一化向量
        Vector3 headForward = Vector3.Normalize(HeadForward.position - Head.position);
        Vector3 headRight = Vector3.Normalize(HeadRight.position - Head.position);

        // 传递向量
        FaceMaterial.SetVector("_HeadForward", headForward);
        FaceMaterial.SetVector("_HeadRight", headRight);
    }
}
