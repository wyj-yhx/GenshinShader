/******************************************************************************
 * 
 *  Description:
 *      1.平滑法线脚本
 *
 *  Author:  WangYanJiang   （二十廿口北心水工）
 *       
 *  Date:  2025
 * 
 ******************************************************************************/
using System;
using System.Collections;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

public class NahidaSmoothNormal : MonoBehaviour
{
    private void Awake()
    {
        SkinnedMeshRenderer smr = GetComponent<SkinnedMeshRenderer>();
        // 安全地创建网格副本，避免修改原始资源
        Mesh mesh = Instantiate(smr.sharedMesh);
        smr.sharedMesh = mesh; // 或 smr.mesh = mesh;

        IEnumerable<IEnumerable<KeyValuePair<Vector3, int>>> groups = mesh.vertices.Select((vertex, index) => new KeyValuePair<Vector3, int>(vertex, index)).GroupBy(pair => pair.Key);

        Vector3[] normals = mesh.normals; ;
        Vector4[] smoothNormals = normals.Select((normal, index) => new Vector4(normal.x, normal.y, normal.z)).ToArray();

        foreach (IEnumerable<KeyValuePair<Vector3, int>> group in groups)
        {
            if (group.Count() == 1)
            {
                continue;
            }

            Vector3 smoothNormal = Vector3.zero;

            foreach (KeyValuePair<Vector3, int> pair in group)
            {
                smoothNormal += normals[pair.Value];
            }

            smoothNormal.Normalize();

            foreach (KeyValuePair<Vector3, int> pair in group)
            {
                smoothNormals[pair.Value] = new Vector4(smoothNormal.x, smoothNormal.y, smoothNormal.z);
            }

        }
        mesh.tangents = smoothNormals;
    }

}
